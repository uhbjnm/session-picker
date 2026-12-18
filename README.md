# Session Picker

[English](#english) | [中文](#中文)

TUI session manager for **Claude Code** and **Codex CLI**.

![Python 3.10+](https://img.shields.io/badge/python-3.10%2B-blue)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-lightgrey)
![License](https://img.shields.io/badge/license-MIT-green)

---

## English

Interactive terminal UI to browse, search and resume previous **Claude Code** / **Codex** sessions.

### Features

- Interactive TUI with keyboard navigation (arrow keys, vim-style j/k)
- CJK-aware column alignment — Chinese, Japanese, Korean characters display correctly
- Shows the session title for Claude Code (`/rename` title first, then auto-generated title, falling back to the first message)
- Search & filter by title, message content, project path, or session ID
- Detail view with token usage statistics
- Auto `cd` to project directory before resuming
- Supports both **Claude Code** and **Codex CLI**
- Works in PowerShell, bash, and zsh

### Quick Install (Windows, PowerShell)

```powershell
git clone https://github.com/uhbjnm/session-picker.git
cd session-picker
powershell -ExecutionPolicy Bypass -File install.ps1
```

Works in Windows PowerShell 5.1 and PowerShell 7 (`pwsh -File install.ps1`). The installer will:

1. Detect Python 3.10+ (prompt for custom path if not found)
2. Install `claude-sessions.py` to `~/.claude/scripts/`
3. Install `codex-sessions.py` to `~/.codex/scripts/`
4. Ask how many Claude accounts you use (default: the existing `~/.claude2`, `~/.claude3`, …). For N ≥ 2 it also creates `claude2` / `cs2` / `csl2` … `claudeN` / `csN` / `cslN`; account N uses `~/.claudeN` as `CLAUDE_CONFIG_DIR`. An existing `claudeN` command is kept as-is
5. Add the functions to the Windows PowerShell profile, and the PowerShell 7 profile if `pwsh` is installed, inside a `# >>> session-picker >>>` block. Re-running replaces the block; older `cs` / `codexs` definitions elsewhere in the profile are removed after saving a backup (`*.bak-<time>`)

### Quick Install (Linux / macOS, bash / zsh)

```bash
git clone https://github.com/uhbjnm/session-picker.git
cd session-picker
bash install.sh
```

Same steps 1–4 as above (uses `python3`). The functions go into a `# >>> session-picker >>>` block in `~/.zshrc` and/or `~/.bashrc` (macOS: `~/.bash_profile`, or `~/.profile` if there is no `~/.bash_profile`), for your login shell plus whichever of these files already exist. Re-running replaces the block. Other shells (e.g. fish): use the manual setup below.

### Manual Setup

**Claude Code:**

```bash
mkdir -p ~/.claude/scripts
cp claude-sessions.py ~/.claude/scripts/
alias cs='python ~/.claude/scripts/claude-sessions.py'
alias csl='python ~/.claude/scripts/claude-sessions.py --list'
```

**Codex:**

```bash
mkdir -p ~/.codex/scripts
cp codex-sessions.py ~/.codex/scripts/
alias codexs='python ~/.codex/scripts/codex-sessions.py'
alias codexsl='python ~/.codex/scripts/codex-sessions.py --list'
```

### Commands

| Command | Description |
|---------|-------------|
| `cs` | Interactive TUI — select and resume a Claude Code session |
| `csl` | List all Claude Code sessions (text mode) |
| `claudeN` / `csN` / `cslN` | Same for Claude account N (N ≥ 2, created by the installer) |
| `codexs` | Interactive TUI — select and resume a Codex session |
| `codexsl` | List all Codex sessions (text mode) |

### Keyboard Shortcuts

| Key | Action |
|-----|--------|
| `↑` `↓` `j` `k` | Navigate up / down |
| `Enter` | Resume selected session |
| `/` | Search / filter |
| `Esc` | Exit search or quit |
| `d` | Toggle detail view |
| `PgUp` `PgDn` | Page scroll |
| `Home` `End` | Jump to first / last |
| `q` | Quit |

### CLI Options

```
python claude-sessions.py [OPTIONS]
python codex-sessions.py  [OPTIONS]
```

| Flag | Description |
|------|-------------|
| `-p`, `--project` | Filter sessions by project path |
| `-l`, `--limit` | Max sessions to load (default: 200) |
| `--list` | Non-interactive text list |
| `-s`, `--select` | Shell wrapper mode (TUI on stderr, result on stdout) |
| `--config-dir` | Claude config directory (default: `~/.claude`, `claude-sessions.py` only) |
| `--claude-cmd` | Command used to resume (default: `claude`, `claude-sessions.py` only) |

For a second Claude account with its own config dir (e.g. `CLAUDE_CONFIG_DIR=~/.claude2` launched via `claude2`); both installers set this up for you; by hand:

```bash
alias cs2='python ~/.claude/scripts/claude-sessions.py --config-dir ~/.claude2 --claude-cmd claude2'
```

### Requirements

- Python 3.10+
- Claude Code CLI (`claude`) and/or Codex CLI (`codex`)

---

## 中文

交互式终端 UI，用于浏览、搜索和恢复 **Claude Code** / **Codex** 的历史会话。

### 功能特性

- 交互式 TUI，支持方向键和 vim 风格 j/k 导航
- CJK 感知的列对齐 — 中日韩字符正确显示
- Claude Code 会话显示会话标题（优先 `/rename` 设置的标题，其次自动生成的标题，都没有时显示首条消息）
- 按标题、消息内容、项目路径或会话 ID 搜索过滤
- 详情视图：Token 用量、持续时长等统计信息
- 恢复会话前自动 `cd` 到对应项目目录
- 同时支持 **Claude Code** 和 **Codex CLI**
- 兼容 PowerShell、bash、zsh

### 快速安装（Windows，PowerShell）

```powershell
git clone https://github.com/uhbjnm/session-picker.git
cd session-picker
powershell -ExecutionPolicy Bypass -File install.ps1
```

支持 Windows PowerShell 5.1 和 PowerShell 7（`pwsh -File install.ps1`）。安装脚本会自动：

1. 检测 Python 3.10+（未找到时提示手动指定路径）
2. 安装 `claude-sessions.py` 到 `~/.claude/scripts/`
3. 安装 `codex-sessions.py` 到 `~/.codex/scripts/`
4. 询问 Claude 账号数量（默认值为已存在的 `~/.claude2`、`~/.claude3` …）。N ≥ 2 时额外创建 `claude2` / `cs2` / `csl2` … `claudeN` / `csN` / `cslN`，账号 N 使用 `~/.claudeN` 作为 `CLAUDE_CONFIG_DIR`；已存在的 `claudeN` 命令保持不变
5. 把函数写入 Windows PowerShell 的 Profile（已安装 `pwsh` 时也写入 PowerShell 7 的 Profile），放在 `# >>> session-picker >>>` 区块中。重复运行会替换该区块；Profile 中其他位置的旧 `cs` / `codexs` 定义会在备份（`*.bak-<时间>`）后移除

### 快速安装（Linux / macOS，bash / zsh）

```bash
git clone https://github.com/uhbjnm/session-picker.git
cd session-picker
bash install.sh
```

步骤 1–4 与上面相同（使用 `python3`）。函数写入 `~/.zshrc` 和/或 `~/.bashrc`（macOS 为 `~/.bash_profile`，没有时用 `~/.profile`）中的 `# >>> session-picker >>>` 区块：写入登录 shell 对应的文件，以及上述文件中已存在的那些。重复运行会替换该区块。其他 shell（如 fish）请参考下方手动安装。

### 手动安装

**Claude Code：**

```bash
mkdir -p ~/.claude/scripts
cp claude-sessions.py ~/.claude/scripts/
alias cs='python ~/.claude/scripts/claude-sessions.py'
alias csl='python ~/.claude/scripts/claude-sessions.py --list'
```

**Codex：**

```bash
mkdir -p ~/.codex/scripts
cp codex-sessions.py ~/.codex/scripts/
alias codexs='python ~/.codex/scripts/codex-sessions.py'
alias codexsl='python ~/.codex/scripts/codex-sessions.py --list'
```

### 命令一览

| 命令 | 说明 |
|------|------|
| `cs` | 交互式 TUI — 选择并恢复 Claude Code 会话 |
| `csl` | 列出所有 Claude Code 会话（文本模式） |
| `claudeN` / `csN` / `cslN` | Claude 第 N 个账号的对应命令（N ≥ 2，由安装脚本创建） |
| `codexs` | 交互式 TUI — 选择并恢复 Codex 会话 |
| `codexsl` | 列出所有 Codex 会话（文本模式） |

### 快捷键

| 按键 | 功能 |
|------|------|
| `↑` `↓` `j` `k` | 上下选择 |
| `Enter` | 恢复选中会话 |
| `/` | 搜索过滤 |
| `Esc` | 退出搜索 / 退出程序 |
| `d` | 切换详情视图 |
| `PgUp` `PgDn` | 翻页 |
| `Home` `End` | 跳到首项 / 末项 |
| `q` | 退出 |

### 命令行参数

```
python claude-sessions.py [选项]
python codex-sessions.py  [选项]
```

| 参数 | 说明 |
|------|------|
| `-p`, `--project` | 按项目路径过滤 |
| `-l`, `--limit` | 最大加载会话数（默认 200） |
| `--list` | 非交互式文本列表 |
| `-s`, `--select` | Shell 包装模式（TUI 输出到 stderr，结果输出到 stdout） |
| `--config-dir` | Claude 配置目录（默认 `~/.claude`，仅 `claude-sessions.py`） |
| `--claude-cmd` | 恢复会话用的命令（默认 `claude`，仅 `claude-sessions.py`） |

多账号场景（例如第二个账号使用 `CLAUDE_CONFIG_DIR=~/.claude2`，通过 `claude2` 启动）；两个安装脚本都会自动配置；手动配置：

```bash
alias cs2='python ~/.claude/scripts/claude-sessions.py --config-dir ~/.claude2 --claude-cmd claude2'
```

### 环境要求

- Python 3.10+
- Claude Code CLI (`claude`) 和/或 Codex CLI (`codex`)

## License

MIT
