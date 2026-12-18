#!/usr/bin/env bash
# Session Picker - installer for Linux / macOS (bash, zsh) / Linux、macOS 安装脚本
#   Install cs (Claude Code) and codexs (Codex) session picker commands.
#   Requirements / 要求: Python 3.10+
#   Usage / 用法: bash install.sh
# Kept compatible with bash 3.2 (macOS default) and BSD userland.

set -e

ok()   { printf '  \033[32m[ok] %s\033[0m\n' "$1"; }
info() { printf '  \033[90m%s\033[0m\n' "$1"; }
warn() { printf '  \033[33m[!!] %s\033[0m\n' "$1"; }
err()  { printf '  \033[31m[x] %s\033[0m\n' "$1"; }

# ── Banner ────────────────────────────────────────────────────────────────────

echo ""
printf '  \033[36mSession Picker - Installer\033[0m\n'
info "=========================="
info "Claude Code (cs) + Codex (codexs)"
echo ""

# ── Locate script files / 定位脚本文件 ────────────────────────────────────────

installer_dir=$(cd "$(dirname "$0")" && pwd)
claude_script="$installer_dir/claude-sessions.py"
codex_script="$installer_dir/codex-sessions.py"

if [ ! -f "$claude_script" ] && [ ! -f "$codex_script" ]; then
    err "claude-sessions.py and codex-sessions.py not found next to install.sh"
    err "Please place install.sh alongside the .py files."
    exit 1
fi

# ── Check Python 3.10+ / 检查 Python 版本 ────────────────────────────────────

py_ok() { "$1" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' >/dev/null 2>&1; }

python_cmd=""
for c in python3 python; do
    if command -v "$c" >/dev/null 2>&1 && py_ok "$c"; then python_cmd=$c; break; fi
done

while [ -z "$python_cmd" ]; do
    echo ""
    warn "Python 3.10+ not found in PATH."
    printf "  Enter Python install directory or executable path ('q' to quit): "
    read -r custom || exit 1
    case $custom in q|Q) exit 1 ;; esac
    custom=${custom/#\~/$HOME}
    if [ -f "$custom" ]; then cand=$custom
    elif [ -x "$custom/python3" ]; then cand="$custom/python3"
    elif [ -x "$custom/bin/python3" ]; then cand="$custom/bin/python3"
    else err "python not found in: $custom"; continue
    fi
    if py_ok "$cand"; then python_cmd=$cand; else err "$cand is not Python 3.10+"; fi
done
ok "Python $("$python_cmd" -c 'import sys; print("%d.%d" % sys.version_info[:2])') ($python_cmd)"

# ── Check CLIs / 检查 CLI 工具 ────────────────────────────────────────────────

has_claude=0; has_codex=0
if command -v claude >/dev/null 2>&1; then has_claude=1; ok "Claude Code CLI"; else info "[--] Claude Code CLI not found (skip cs)"; fi
if command -v codex >/dev/null 2>&1;  then has_codex=1;  ok "Codex CLI";       else info "[--] Codex CLI not found (skip codexs)"; fi
if [ "$has_claude" = 0 ] && [ "$has_codex" = 0 ]; then
    warn "Neither claude nor codex found. Commands will install but resume won't work."
fi

# ── Install scripts / 安装脚本文件 ────────────────────────────────────────────

installed_claude=0; installed_codex=0

if [ -f "$claude_script" ]; then
    mkdir -p "$HOME/.claude/scripts"
    cp "$claude_script" "$HOME/.claude/scripts/claude-sessions.py"
    ok "Installed: ~/.claude/scripts/claude-sessions.py"
    installed_claude=1
fi

if [ -f "$codex_script" ]; then
    mkdir -p "$HOME/.codex/scripts"
    cp "$codex_script" "$HOME/.codex/scripts/codex-sessions.py"
    ok "Installed: ~/.codex/scripts/codex-sessions.py"
    installed_codex=1
fi

# ── Claude accounts / Claude 多账号 ───────────────────────────────────────────

account_count=1
if [ "$installed_claude" = 1 ]; then
    # Default to the accounts already set up (~/.claude2, ~/.claude3, ...)
    default_count=1
    for d in "$HOME"/.claude[0-9]*; do
        n=${d##*/.claude}
        case $n in ''|*[!0-9]*) continue ;; esac
        if [ -d "$d" ] && [ "$n" -gt "$default_count" ]; then default_count=$n; fi
    done

    echo ""
    info "Account N >= 2 gets claudeN / csN / cslN, with its own config dir ~/.claudeN"
    info "账号 N >= 2 会创建 claudeN / csN / cslN，配置目录为 ~/.claudeN"
    while :; do
        printf '  How many Claude accounts? / Claude 账号数量 [%s]: ' "$default_count"
        read -r answer || answer=""
        answer=$(printf '%s' "$answer" | tr -d '[:space:]')
        if [ -z "$answer" ]; then account_count=$default_count; break; fi
        case $answer in
            [1-9]|[1-9][0-9]) account_count=$answer; break ;;
        esac
        err "Enter a number from 1 to 99 / 请输入 1-99 的数字"
    done
fi

# ── Shell rc files / Shell 配置文件 ───────────────────────────────────────────

# zsh: ~/.zshrc. bash: ~/.bashrc on Linux; on macOS Terminal starts login shells, which read
# ~/.bash_profile (or ~/.profile when there is no ~/.bash_profile). Use the shells in use or already configured.
zsh_rc="${ZDOTDIR:-$HOME}/.zshrc"
if [ "$(uname -s)" = Darwin ]; then
    bash_rc="$HOME/.bash_profile"
    if [ ! -f "$bash_rc" ] && [ -f "$HOME/.profile" ]; then bash_rc="$HOME/.profile"; fi
else
    bash_rc="$HOME/.bashrc"
fi

targets=()
case ${SHELL##*/} in
    zsh)  targets+=("$zsh_rc") ;;
    bash) targets+=("$bash_rc") ;;
esac
if [ -f "$zsh_rc" ] && [ "${SHELL##*/}" != zsh ]; then targets+=("$zsh_rc"); fi
if [ -f "$bash_rc" ] && [ "${SHELL##*/}" != bash ]; then targets+=("$bash_rc"); fi

if [ ${#targets[@]} -eq 0 ]; then
    echo ""
    warn "No bash/zsh config found for shell '${SHELL##*/}'; add the commands manually (see README)."
    exit 0
fi

begin_mark="# >>> session-picker >>>"
end_mark="# <<< session-picker <<<"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

# Copy of an rc file without our block (re-runs replace it) and without trailing blank lines
strip_block() {
    if [ ! -f "$1" ]; then : > "$2"; return 0; fi
    LC_ALL=C awk -v b="$begin_mark" -v e="$end_mark" '
        $0 == b { skip = 1; next }
        skip { if ($0 == e) skip = 0; next }
        /^[[:space:]]*$/ { blank = blank $0 "\n"; next }
        { printf "%s", blank; blank = ""; print }
    ' "$1" > "$2"
}

i=0
for rc in "${targets[@]}"; do
    strip_block "$rc" "$tmp_dir/rc$i"
    i=$((i + 1))
done

# Is NAME already a function or alias in the user's own rc content?
defined_in_rc() {
    cat "$tmp_dir"/rc* | grep -Eq "^[[:space:]]*(function[[:space:]]+$1([[:space:](]|\$)|$1[[:space:]]*\(\)|alias[[:space:]]+$1=)"
}

# Single-quote a value for the generated shell code
sq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
py=$(sq "$python_cmd")

# ── Build block / 生成配置块 ──────────────────────────────────────────────────

names=""
help_lines=""
add_help() { help_lines="$help_lines$(printf '    %-8s - %s' "$1" "$2")
"; }

# Picker function: $1 name, $2 script, $3 extra args, $4 resume command (word-split on purpose)
picker_fn() {
    cat <<EOF
$1() {
    local out sid proj
    out=\$($py "$2" --select$3 "\$@") || return
    sid=\$(printf '%s\n' "\$out" | sed -n 1p)
    proj=\$(printf '%s\n' "\$out" | sed -n 2p)
    [ -n "\$sid" ] || return 0
    if [ -n "\$proj" ] && [ -d "\$proj" ]; then cd "\$proj" || return; fi
    $4 "\$sid"
}
EOF
}

body=""
if [ "$installed_claude" = 1 ]; then
    n=1
    while [ "$n" -le "$account_count" ]; do
        if [ "$n" = 1 ]; then s=""; select_args=""; list_args=""; label=""
        else
            s=$n
            select_args=" --config-dir \"\$HOME/.claude$s\""
            list_args="$select_args --claude-cmd claude$s"
            label=", account $n"
            # Keep a claudeN the user already has (on PATH, or a function/alias in their rc)
            if existing=$(command -v "claude$s" 2>/dev/null); then
                add_help "claude$s" "kept existing: $existing"
            elif defined_in_rc "claude$s"; then
                add_help "claude$s" "kept existing function/alias in rc"
            else
                body="$body
claude$s() { CLAUDE_CONFIG_DIR=\"\$HOME/.claude$s\" claude \"\$@\"; }"
                names="$names claude$s"
                add_help "claude$s" "Claude Code, account $n (~/.claude$s)"
            fi
        fi
        body="$body
$(picker_fn "cs$s" "\$HOME/.claude/scripts/claude-sessions.py" "$select_args" "claude$s --resume")
csl$s() { $py \"\$HOME/.claude/scripts/claude-sessions.py\" --list$list_args \"\$@\"; }"
        names="$names cs$s csl$s"
        add_help "cs$s" "Claude Code session picker$label (TUI)"
        add_help "csl$s" "Claude Code session list$label"
        n=$((n + 1))
    done
fi

if [ "$installed_codex" = 1 ]; then
    body="$body
$(picker_fn codexs "\$HOME/.codex/scripts/codex-sessions.py" "" "codex resume")
codexsl() { $py \"\$HOME/.codex/scripts/codex-sessions.py\" --list \"\$@\"; }"
    names="$names codexs codexsl"
    add_help codexs "Codex session picker (TUI)"
    add_help codexsl "Codex session list"
fi

# Aliases with these names (e.g. from the manual setup in README) would break the function definitions
block="$begin_mark
unalias$names 2>/dev/null$body
$end_mark"

# ── Write rc files / 写入配置 ─────────────────────────────────────────────────

echo ""
i=0
for rc in "${targets[@]}"; do
    stripped="$tmp_dir/rc$i"
    if [ -s "$stripped" ]; then
        { cat "$stripped"; echo ""; printf '%s\n' "$block"; } > "$stripped.new"
    else
        printf '%s\n' "$block" > "$stripped.new"
    fi
    mkdir -p "$(dirname "$rc")"
    # cat instead of mv keeps symlinked dotfiles and file permissions
    cat "$stripped.new" > "$rc"
    ok "Shell config updated: $rc"
    i=$((i + 1))
done

# ── Done / 完成 ──────────────────────────────────────────────────────────────

echo ""
printf '  \033[36mInstallation complete!\033[0m\n'
info "──────────────────────────────────────"
printf '%s' "$help_lines"
if [ "$account_count" -ge 2 ]; then
    echo ""
    info "The first run of claudeN asks you to log in to account N."
fi
echo ""
for rc in "${targets[@]}"; do info "Reload now:  source $rc"; done
echo ""
