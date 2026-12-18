<#
.SYNOPSIS
    Session Picker - One-click installer / 一键安装脚本
.DESCRIPTION
    Install cs (Claude Code) and codexs (Codex) session picker commands.
    安装 cs (Claude Code) 和 codexs (Codex) 会话选择器命令。
.NOTES
    Requirements / 要求: Python 3.10+
    Usage / 用法: powershell -ExecutionPolicy Bypass -File install.ps1
#>

$ErrorActionPreference = "Stop"

# ── Banner ────────────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "  Session Picker - Installer" -ForegroundColor Cyan
Write-Host "  ==========================" -ForegroundColor DarkGray
Write-Host "  Claude Code (cs) + Codex (codexs)" -ForegroundColor DarkGray
Write-Host ""

if ($IsLinux -or $IsMacOS) {
    Write-Host "  [x] install.ps1 is for Windows. On Linux / macOS run: bash install.sh" -ForegroundColor Red
    exit 1
}

# ── Locate script files / 定位脚本文件 ────────────────────────────────────────

$installerDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$claudeScript = Join-Path $installerDir "claude-sessions.py"
$codexScript  = Join-Path $installerDir "codex-sessions.py"

$hasClaudeScript = Test-Path $claudeScript
$hasCodexScript  = Test-Path $codexScript

if (-not $hasClaudeScript -and -not $hasCodexScript) {
    Write-Host "  [x] claude-sessions.py and codex-sessions.py not found next to install.ps1" -ForegroundColor Red
    Write-Host "      Please place install.ps1 alongside the .py files." -ForegroundColor Red
    exit 1
}

# ── Check Python 3.10+ / 检查 Python 版本 ────────────────────────────────────

function Test-Python {
    param([string]$PythonCmd)
    try {
        $ver = & $PythonCmd -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $ver) { return $null }
        $parts = $ver.Split(".")
        $major = [int]$parts[0]
        $minor = [int]$parts[1]
        if ($major -ge 3 -and $minor -ge 10) {
            return @{ Version = $ver; Command = $PythonCmd }
        }
        Write-Host "  [x] $PythonCmd version $ver < 3.10" -ForegroundColor Red
        return $null
    } catch {
        return $null
    }
}

$pythonExe = $null
foreach ($candidate in @("python", "python3", "py")) {
    $cmd = Get-Command $candidate -ErrorAction SilentlyContinue
    if ($cmd) {
        $result = if ($candidate -eq "py") { Test-Python "py -3" } else { Test-Python $candidate }
        if ($result) {
            $pythonExe = $result.Command
            Write-Host "  [ok] Python $($result.Version) ($pythonExe)" -ForegroundColor Green
            break
        }
    }
}

while (-not $pythonExe) {
    Write-Host ""
    Write-Host "  Python 3.10+ not found in PATH." -ForegroundColor Yellow
    $customPath = Read-Host "  Enter Python install directory or exe path ('q' to quit)"
    if ($customPath -eq 'q' -or $customPath -eq 'Q') { exit 1 }

    $customPath = $customPath.Trim('"', "'", ' ')
    if (Test-Path (Join-Path $customPath "python.exe")) {
        $candidate = Join-Path $customPath "python.exe"
    } elseif (Test-Path $customPath -PathType Leaf) {
        $candidate = $customPath
    } else {
        Write-Host "  [x] python.exe not found in: $customPath" -ForegroundColor Red
        continue
    }

    $result = Test-Python $candidate
    if ($result) {
        $pythonExe = $result.Command
        Write-Host "  [ok] Python $($result.Version) ($pythonExe)" -ForegroundColor Green
    }
}

# ── Check CLIs / 检查 CLI 工具 ────────────────────────────────────────────────

$hasClaude = [bool](Get-Command claude -ErrorAction SilentlyContinue)
$hasCodex  = [bool](Get-Command codex -ErrorAction SilentlyContinue)

if ($hasClaude) { Write-Host "  [ok] Claude Code CLI" -ForegroundColor Green }
else            { Write-Host "  [--] Claude Code CLI not found (skip cs)" -ForegroundColor DarkGray }

if ($hasCodex)  { Write-Host "  [ok] Codex CLI" -ForegroundColor Green }
else            { Write-Host "  [--] Codex CLI not found (skip codexs)" -ForegroundColor DarkGray }

if (-not $hasClaude -and -not $hasCodex) {
    Write-Host "  [!!] Neither claude nor codex found. Commands will install but resume won't work." -ForegroundColor Yellow
}

# ── Install scripts / 安装脚本文件 ────────────────────────────────────────────

$installed = @()

if ($hasClaudeScript) {
    $destDir = Join-Path $HOME ".claude\scripts"
    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    Copy-Item -Path $claudeScript -Destination (Join-Path $destDir "claude-sessions.py") -Force
    Write-Host "  [ok] Installed: ~/.claude/scripts/claude-sessions.py" -ForegroundColor Green
    $installed += "claude"
}

if ($hasCodexScript) {
    $destDir = Join-Path $HOME ".codex\scripts"
    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    Copy-Item -Path $codexScript -Destination (Join-Path $destDir "codex-sessions.py") -Force
    Write-Host "  [ok] Installed: ~/.codex/scripts/codex-sessions.py" -ForegroundColor Green
    $installed += "codex"
}

# ── Claude accounts / Claude 多账号 ───────────────────────────────────────────

$accountCount = 1
if ($installed -contains "claude") {
    # Default to the accounts already set up (~/.claude2, ~/.claude3, ...)
    $defaultCount = 1
    foreach ($dir in Get-ChildItem -Path $HOME -Directory -Filter ".claude*" -Force -ErrorAction SilentlyContinue) {
        if ($dir.Name -match '^\.claude(\d+)$' -and [int]$Matches[1] -gt $defaultCount) { $defaultCount = [int]$Matches[1] }
    }

    Write-Host ""
    Write-Host "  Account N >= 2 gets claudeN / csN / cslN, with its own config dir ~/.claudeN" -ForegroundColor DarkGray
    Write-Host "  账号 N >= 2 会创建 claudeN / csN / cslN，配置目录为 ~/.claudeN" -ForegroundColor DarkGray
    while ($true) {
        $answer = "$(Read-Host "  How many Claude accounts? / Claude 账号数量 [$defaultCount]")".Trim()
        if (-not $answer) { $accountCount = $defaultCount; break }
        if ($answer -match '^\d{1,2}$' -and [int]$answer -ge 1) { $accountCount = [int]$answer; break }
        Write-Host "  [x] Enter a number from 1 to 99 / 请输入 1-99 的数字" -ForegroundColor Red
    }
}

# ── Profile helpers / Profile 读写 ────────────────────────────────────────────

# Read a profile in its own encoding, so existing (possibly non-ASCII) content is written back unchanged
function Read-ProfileFile {
    param([string]$Path)
    if (-not (Test-Path $Path)) {
        # New file: UTF-8 with BOM is read correctly by both Windows PowerShell 5.1 and PowerShell 7
        return @{ Text = ""; Encoding = [Text.UTF8Encoding]::new($true) }
    }
    $bytes = [IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        $enc = [Text.UTF8Encoding]::new($true)
    } elseif ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        $enc = [Text.UnicodeEncoding]::new($false, $true)
    } else {
        try {
            $null = [Text.UTF8Encoding]::new($false, $true).GetString($bytes)
            $enc = [Text.UTF8Encoding]::new($false)
        } catch {
            # Not UTF-8 (e.g. ANSI written by Windows PowerShell): Latin-1 maps bytes 1:1, so they survive as-is
            $enc = [Text.Encoding]::GetEncoding(28591)
        }
    }
    $skip = $enc.GetPreamble().Length
    return @{ Text = $enc.GetString($bytes, $skip, $bytes.Length - $skip); Encoding = $enc }
}

# Remove top-level definitions of the functions this installer owns (older installer formats or
# hand-written copies), each with a "# ...session..." header comment directly above it.
# Returns $null when the profile doesn't parse, so it is never edited blindly.
function Remove-OwnFunctions {
    param([string]$Text, [string]$NamePattern)
    $parseErrors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseInput($Text, [ref]$null, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) { return $null }

    $defs = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false))
    $own = @($defs | Where-Object { $_.Name -match $NamePattern } | Sort-Object { $_.Extent.StartOffset } -Descending)
    foreach ($d in $own) {
        $start = $d.Extent.StartOffset
        $end = $d.Extent.EndOffset
        $lineStart = if ($start -gt 0) { $Text.LastIndexOf("`n", $start - 1) + 1 } else { 0 }
        if ($Text.Substring($lineStart, $start - $lineStart).Trim() -eq "") {
            $start = $lineStart
            if ($start -gt 0) {
                $prevStart = if ($start -ge 2) { $Text.LastIndexOf("`n", $start - 2) + 1 } else { 0 }
                if ($Text.Substring($prevStart, $start - $prevStart) -match '^\s*#.*session') { $start = $prevStart }
            }
        }
        if ($Text.Substring($end) -match '^[ \t]*\r?\n') { $end += $Matches[0].Length }
        $Text = $Text.Remove($start, $end - $start)
    }

    return @{
        Text    = $Text
        Removed = $own.Count
        Others  = @($defs | Where-Object { $_.Name -notmatch $NamePattern } | ForEach-Object { $_.Name })
    }
}

# ── Update PowerShell profiles / 更新 PowerShell 配置 ─────────────────────────

# Windows PowerShell 5.1 and PowerShell 7 have separate profiles: update both,
# whichever of them is running this installer
$docsDir = Split-Path (Split-Path $PROFILE -Parent) -Parent
$profilePaths = @(Join-Path $docsDir "WindowsPowerShell\Microsoft.PowerShell_profile.ps1")
if ($PSVersionTable.PSEdition -eq "Core" -or (Get-Command pwsh -ErrorAction SilentlyContinue)) {
    $profilePaths += Join-Path $docsDir "PowerShell\Microsoft.PowerShell_profile.ps1"
}

$beginMarker = "# >>> session-picker >>>"
$endMarker   = "# <<< session-picker <<<"
$blockPattern = "(?ms)(\r?\n)*^$([regex]::Escape($beginMarker)).*?^$([regex]::Escape($endMarker))[^\r\n]*"

$ownNames = @()
if ($installed -contains "claude") { $ownNames += 'cs\d*', 'csl\d*' }
if ($installed -contains "codex")  { $ownNames += 'codexsl?' }
$ownPattern = '^(' + ($ownNames -join '|') + ')$'

$profiles = foreach ($path in $profilePaths) {
    $file = Read-ProfileFile $path
    $text = [regex]::Replace($file.Text, $blockPattern, "")
    $cleaned = Remove-OwnFunctions -Text $text -NamePattern $ownPattern
    [pscustomobject]@{
        Path     = $path
        Encoding = $file.Encoding
        Parsed   = [bool]$cleaned
        Text     = $(if ($cleaned) { $cleaned.Text } else { $text })
        Removed  = $(if ($cleaned) { $cleaned.Removed } else { 0 })
        Others   = $(if ($cleaned) { $cleaned.Others } else { @() })
    }
}
$userFunctions = @($profiles | ForEach-Object { $_.Others })

# Build profile block
$blockLines = @($beginMarker)
$commandHelp = @()

if ($installed -contains "claude") {
    for ($i = 1; $i -le $accountCount; $i++) {
        $n = if ($i -eq 1) { "" } else { "$i" }
        $claudeCmd = "claude$n"
        $selectArgs = ""
        $listArgs = ""
        $label = ""
        if ($i -ge 2) {
            $selectArgs = " --config-dir `"`$HOME\.claude$n`""
            $listArgs = "$selectArgs --claude-cmd $claudeCmd"
            $label = ", account $i"
            # Keep a claudeN the user already has (e.g. claude2.cmd on PATH, or a function in the profile)
            $existing = Get-Command $claudeCmd -CommandType Application, ExternalScript -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($existing) {
                $commandHelp += "{0,-8} - kept existing: {1}" -f $claudeCmd, $existing.Source
            } elseif ($userFunctions -contains $claudeCmd) {
                $commandHelp += "{0,-8} - kept existing function in profile" -f $claudeCmd
            } else {
                $blockLines += @"
function $claudeCmd {
    `$prev = `$env:CLAUDE_CONFIG_DIR
    `$env:CLAUDE_CONFIG_DIR = "`$HOME\.claude$n"
    try { claude @args } finally { `$env:CLAUDE_CONFIG_DIR = `$prev }
}
"@
                $commandHelp += "{0,-8} - Claude Code, account $i (~/.claude$n)" -f $claudeCmd
            }
        }
        $blockLines += @"
function cs$n {
    `$result = & "$pythonExe" "`$HOME\.claude\scripts\claude-sessions.py" --select$selectArgs @args
    if (`$result) {
        `$lines = `$result -split "``n"
        `$sid = `$lines[0].Trim()
        `$proj = if (`$lines.Count -gt 1) { `$lines[1].Trim() } else { "" }
        if (`$sid) {
            if (`$proj -and (Test-Path `$proj)) { Set-Location `$proj }
            $claudeCmd --resume `$sid
        }
    }
}
function csl$n { & "$pythonExe" "`$HOME\.claude\scripts\claude-sessions.py" --list$listArgs @args }
"@
        $commandHelp += "{0,-8} - Claude Code session picker$label (TUI)" -f "cs$n"
        $commandHelp += "{0,-8} - Claude Code session list$label" -f "csl$n"
    }
}

if ($installed -contains "codex") {
    $blockLines += @"
function codexs {
    `$result = & "$pythonExe" "`$HOME\.codex\scripts\codex-sessions.py" --select @args
    if (`$result) {
        `$lines = `$result -split "``n"
        `$sid = `$lines[0].Trim()
        `$proj = if (`$lines.Count -gt 1) { `$lines[1].Trim() } else { "" }
        if (`$sid) {
            if (`$proj -and (Test-Path `$proj)) { Set-Location `$proj }
            codex resume `$sid
        }
    }
}
function codexsl { & "$pythonExe" "`$HOME\.codex\scripts\codex-sessions.py" --list @args }
"@
    $commandHelp += "{0,-8} - Codex session picker (TUI)" -f "codexs"
    $commandHelp += "{0,-8} - Codex session list" -f "codexsl"
}

$blockLines += $endMarker
$profileBlock = $blockLines -join "`n"

# Write: the block replaces any earlier one and goes at the end of the profile
Write-Host ""
foreach ($p in $profiles) {
    if (-not $p.Parsed) {
        Write-Host "  [!!] $($p.Path) has syntax errors; old cs/codexs definitions in it were left as-is" -ForegroundColor Yellow
    }
    if ($p.Removed -gt 0) {
        $backup = "$($p.Path).bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item -Path $p.Path -Destination $backup
        Write-Host "  [ok] Removed $($p.Removed) old definition(s), backup: $backup" -ForegroundColor Green
    }
    $nl = if ($p.Text.Contains("`n") -and -not $p.Text.Contains("`r`n")) { "`n" } else { "`r`n" }
    $body = $p.Text.TrimEnd()
    $newText = $(if ($body) { $body + $nl + $nl } else { "" }) + ($profileBlock -replace '\r?\n', $nl) + $nl
    New-Item -ItemType Directory -Force -Path (Split-Path $p.Path -Parent) | Out-Null
    [IO.File]::WriteAllBytes($p.Path, [byte[]]($p.Encoding.GetPreamble() + $p.Encoding.GetBytes($newText)))
    Write-Host "  [ok] Profile updated: $($p.Path)" -ForegroundColor Green
}

# Client Windows defaults Windows PowerShell to the Restricted policy, which keeps its profile from loading
$wpPolicy = $null
try {
    $wpPolicy = powershell -NoProfile -Command {
        $p = Get-ExecutionPolicy -List | Where-Object { $_.Scope -ne "Process" -and $_.ExecutionPolicy -ne "Undefined" } | Select-Object -First 1
        if ($p) { "$($p.ExecutionPolicy)" } else { "Restricted" }
    }
} catch { }
if ($wpPolicy -in "Restricted", "AllSigned") {
    Write-Host "  [!!] Windows PowerShell execution policy is $wpPolicy, so its profile won't load." -ForegroundColor Yellow
    Write-Host "       Fix: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned" -ForegroundColor Yellow
}

# ── Done / 完成 ──────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "  Installation complete!" -ForegroundColor Cyan
Write-Host "  ──────────────────────────────────────" -ForegroundColor DarkGray

foreach ($line in $commandHelp) {
    Write-Host "    $line" -ForegroundColor White
}
if ($accountCount -ge 2) {
    Write-Host ""
    Write-Host "  The first run of claudeN asks you to log in to account N." -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "  Reload now:  . `$PROFILE" -ForegroundColor DarkGray
Write-Host ""
