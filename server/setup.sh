#!/usr/bin/env bash
# Prepare a fresh Debian/Ubuntu VPS: a sudo user, key-only SSH, a firewall and
# automatic security updates. Run as root; safe to run again.
#
#   curl -fsSL https://raw.githubusercontent.com/Ccccraz/.dotfiles/main/server/setup.sh | bash -s -- --user NAME
#
# Options:
#   --user NAME      login user to create; asks for its sudo password once
#   --github LOGIN   take the user's SSH keys from https://github.com/LOGIN.keys;
#                    without it, asks for a public key to paste (replaces the current ones)
set -euo pipefail

usage() {
    echo "usage: setup.sh --user NAME [--github LOGIN]"
}

# Everything runs inside main so `curl | bash` reads the whole script first.
main() {
    local user="" github=""
    while [ $# -gt 0 ]; do
        case "$1" in
            --user) user="${2:-}"; shift 2 ;;
            --github) github="${2:-}"; shift 2 ;;
            -h|--help) usage; return 0 ;;
            *) echo "unknown argument: $1" >&2; usage >&2; return 1 ;;
        esac
    done
    [ -n "$user" ] || { usage >&2; return 1; }
    [ "$(id -u)" -eq 0 ] || { echo "run as root" >&2; return 1; }
    command -v apt-get >/dev/null || { echo "needs Debian or Ubuntu (apt)" >&2; return 1; }

    export DEBIAN_FRONTEND=noninteractive
    apt-get update -q
    apt-get upgrade -yq
    apt-get install -yq sudo curl git openssh-server ufw unattended-upgrades

    # User in the sudo group. Its password is for sudo only: SSH takes keys only.
    id "$user" >/dev/null 2>&1 || useradd -m -s /bin/bash "$user"
    usermod -aG sudo "$user"
    if [ "$(passwd -S "$user" | awk '{ print $2 }')" != P ]; then
        echo "set a sudo password for $user"
        passwd "$user" </dev/tty
    fi

    # Keys: from GitHub, or pasted here, replacing the current ones. On a
    # rerun an empty answer keeps them. Stop before touching sshd unless
    # there is a valid key.
    local home ssh_dir keys line
    home="$(getent passwd "$user" | cut -d: -f6)"
    ssh_dir="$home/.ssh"
    keys="$(mktemp)"
    if [ -n "$github" ]; then
        curl -fsSL "https://github.com/$github.keys" >"$keys"
    else
        if [ -s "$ssh_dir/authorized_keys" ]; then
            echo "current SSH keys of $user:"
            ssh-keygen -lf "$ssh_dir/authorized_keys" || true
            echo "paste a public key to replace them (one line), or press Enter to keep them:"
        else
            echo "paste the SSH public key for $user (one line), then press Enter:"
        fi
        read -r line </dev/tty
        if [ -z "$line" ] && [ -s "$ssh_dir/authorized_keys" ]; then
            cp "$ssh_dir/authorized_keys" "$keys"
        else
            printf '%s\n' "$line" >"$keys"
        fi
    fi
    if ! ssh-keygen -lf "$keys" >/dev/null 2>&1; then
        rm -f "$keys"
        echo "no valid SSH public key for $user; SSH settings and keys left as they were" >&2
        return 1
    fi
    install -d -m 700 -o "$user" -g "$user" "$ssh_dir"
    install -m 600 -o "$user" -g "$user" "$keys" "$ssh_dir/authorized_keys"
    rm -f "$keys"

    # Key-only SSH, no root login. sshd uses the first value it reads, and
    # 00- sorts before cloud images' 50-cloud-init.conf.
    install -d /etc/ssh/sshd_config.d
    cat >/etc/ssh/sshd_config.d/00-hardening.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
EOF
    sshd -t
    systemctl reload ssh 2>/dev/null || systemctl reload sshd

    # Firewall: only SSH in, on whatever port sshd listens.
    local port
    port="$(sshd -T | awk '$1 == "port" && !p { print $2; p = 1 }')"
    ufw allow "$port/tcp" comment ssh
    ufw --force enable

    # Install security updates daily.
    printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' \
        >/etc/apt/apt.conf.d/20auto-upgrades

    echo "done: log in as $user with your key (ssh $user@<host> -p $port) before closing this session"
}

main "$@"
