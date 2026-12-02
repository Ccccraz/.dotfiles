# dotfiles

我的配置文件仓库,用 [mise bootstrap](https://mise.jdx.dev/bootstrap.html) 声明式管理:系统包、CLI 工具、配置文件链接、登录 shell 都写在 `mise/` 下。

## 安装

macOS / Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/Ccccraz/.dotfiles/main/install.sh | bash -s -- --preset full
```

Windows(先在 设置 → 系统 → 开发者选项 打开开发者模式):

```powershell
irm https://raw.githubusercontent.com/Ccccraz/.dotfiles/main/install.ps1 | iex
```

加 `--dry-run`(Windows 为 `-DryRun`)只预览。脚本会安装 mise,把仓库 clone 到 `~/.dotfiles`,把 `~/.config/mise` 链接到 `~/.dotfiles/mise`,再执行 `mise -E <preset> bootstrap`。预设记在 `mise/miserc.local.toml`(不入库),之后直接 `mise bootstrap --update` 即可同步。

## 预设

| 预设 | 平台 | 内容 |
|------|------|------|
| `full` | macOS、Linux、Windows | 完全控制的开发机:nushell(登录 shell)、Ghostty、aerospace、LazyVim、Maple Mono 字体、全部 CLI 工具、agents |
| `minimal` | Linux | 基础 dev 环境:zsh(登录 shell)+ 插件、starship、carapace、neovim、lazygit、uv、btop;入站不设限,给实验设备用 |
| `server` | Linux | `minimal` 加防火墙:ufw 默认拒绝入站,只放行 SSH(`mise -E minimal,server`)。服务需要的其他端口由服务自己的部署加规则 |
| `netbird` | Linux | 附加层:从 NetBird 官方 apt 源装客户端并作为服务运行。和其他预设组合,如 `--preset server,netbird` |

`--preset` 可以用逗号组合多个预设。

## NetBird

`netbird` 层只负责安装和运行客户端;加入网络要用 setup key,它是凭证,不入库,每台机器手动执行一次:

```bash
sudo netbird up --setup-key <key>
```

在 NetBird 后台给不同用途的机器建不同的 setup key,并设置自动加入的组(比如服务器进 `servers`),新机器加入后就直接套用对应的访问策略。

已经用 NetBird 官方脚本装过的机器,先删掉脚本加的 apt 源,否则和 mise 加的源 `Signed-By` 冲突,`apt-get update` 会失败:

```bash
sudo rm /etc/apt/sources.list.d/netbird.list /usr/share/keyrings/netbird-archive-keyring.gpg
```

## SSH

所有 Linux 预设都装 openssh-server,并且只允许密钥登录、禁止 root 登录(`/etc/ssh/sshd_config.d/00-keys-only.conf`)。所以**先把公钥传上去,再跑预设**,否则会把自己锁在外面。每台机器建议在 Bitwarden 里单独建一把密钥,公钥存成 `~/.ssh/<分组>/<主机>.pub`,在 Mac 上:

```bash
ssh-copy-id -i ~/.ssh/home/node-1.pub ccccr@node-1.local
```

然后在那台机器上用 `--preset minimal` 或 `--preset server` 跑上面的安装命令。跑完先另开终端确认能用密钥登录,再关掉当前会话。

## 目录

| 路径 | 内容 |
|------|------|
| `mise/config.toml` | 各预设共用:公共 CLI 工具、starship、git 配置、仅密钥登录的 SSH |
| `mise/config.<preset>.toml` | 预设专属(`server` 叠加在 `minimal` 上):系统包(apt/brew/winget/scoop)、工具、配置链接、登录 shell |
| `shell/` | nushell、zsh、pwsh、starship 配置 |
| `tools/` | git、nvim(LazyVim)、ghostty、yazi、aerospace 配置 |
| `agents/` | AI 工具共享指令与 skills,见 [agents/README.md](agents/README.md) |

## 维护

- 一键升级:在 nushell 里执行 `update`,依次升级 mise、所有工具(配置里都写 `latest`)、系统包、brew 和 uv tool。
- 升级系统包:`mise bootstrap packages upgrade`。
- 新增配置链接:在对应 `mise/*.toml` 的 `[dotfiles]` 里加一项,然后 `mise bootstrap --only dotfiles`。
