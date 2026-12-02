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
| `minimal` | Linux | 基础 dev 环境:zsh(登录 shell)+ 插件、starship、carapace、neovim、lazygit、uv、btop |

## 服务器

新的 Debian/Ubuntu 服务器先用 root(或 sudo)跑一次 `server/setup.sh`:建一个 sudo 用户(首次运行时提示设置 sudo 密码,SSH 不能用它登录)、只允许密钥登录 SSH、禁止 root 登录、ufw 只放行 SSH、每天自动装安全更新。可以重复执行。

```bash
curl -fsSL https://raw.githubusercontent.com/Ccccraz/.dotfiles/main/server/setup.sh | sudo bash -s -- --user NAME
```

脚本会提示粘贴一行公钥(建议每台服务器在 Bitwarden 里单独建一把);也可以用 `--github LOGIN` 改从 `https://github.com/LOGIN.keys` 取。粘贴的公钥会替换已有的;重复执行时直接回车则保留已有的。公钥无效时脚本停下,不动 sshd。跑完先另开终端确认能用密钥登录,再关掉当前会话。需要开发环境再按上面的 `minimal` 预设安装。

## 目录

| 路径 | 内容 |
|------|------|
| `mise/config.toml` | 各预设共用:公共 CLI 工具、starship、git 配置 |
| `mise/config.<preset>.toml` | 预设专属:系统包(apt/brew/winget/scoop)、工具、配置链接、登录 shell |
| `shell/` | nushell、zsh、pwsh、starship 配置 |
| `server/` | VPS 初始化脚本 `setup.sh` |
| `tools/` | git、nvim(LazyVim)、ghostty、yazi、aerospace 配置 |
| `agents/` | AI 工具共享指令与 skills,见 [agents/README.md](agents/README.md) |

## 维护

- 一键升级:在 nushell 里执行 `update`,依次升级 mise、所有工具(配置里都写 `latest`)、系统包、brew 和 uv tool。
- 升级系统包:`mise bootstrap packages upgrade`。
- 新增配置链接:在对应 `mise/*.toml` 的 `[dotfiles]` 里加一项,然后 `mise bootstrap --only dotfiles`。
