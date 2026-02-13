param(
    [string]$CodexConfigPath = "$env:USERPROFILE\.codex\config.toml",
    [string]$CodexScriptsPath = "$env:USERPROFILE\.codex\scripts",
    [string]$MemoryRoot = "$env:USERPROFILE\AgentSessionMemory",
    [switch]$RemoveMemoryRoot
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $CodexConfigPath)) {
    throw "config.toml not found: $CodexConfigPath"
}

$configDir = Split-Path -Parent $CodexConfigPath
$configName = Split-Path -Leaf $CodexConfigPath
$backups = Get-ChildItem -Path $configDir -Filter "$configName.bak-*" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending

$restoredFromBackup = $false
if ($backups -and $backups.Count -gt 0) {
    Copy-Item -LiteralPath $backups[0].FullName -Destination $CodexConfigPath -Force
    $restoredFromBackup = $true
}
else {
    $raw = Get-Content -LiteralPath $CodexConfigPath -Raw

    $notifyPattern = '(?ms)^\s*notify\s*=\s*\[[^\]]*agent-session-memory-notify\.ps1[^\]]*?\]\s*(\r?\n)?'
    $raw = [regex]::Replace($raw, $notifyPattern, '')

    $devSinglePattern = "(?ms)^\s*developer_instructions\s*=\s*'''(?<body>[\s\S]*?)'''\s*(\r?\n)?"
    $devDoublePattern = '(?ms)^\s*developer_instructions\s*=\s*"""(?<body>[\s\S]*?)"""\s*(\r?\n)?'
    $managedStart = '# >>> AGENT_SESSION_MEMORY_MANAGED >>>'
    $managedEnd = '# <<< AGENT_SESSION_MEMORY_MANAGED <<<'
    $managedBlockPattern = "(?ms)\s*$([regex]::Escape($managedStart))[\s\S]*?$([regex]::Escape($managedEnd))\s*"

    $singleMatch = [regex]::Match($raw, $devSinglePattern)
    $doubleMatch = [regex]::Match($raw, $devDoublePattern)
    if ($singleMatch.Success -or $doubleMatch.Success) {
        $match = if ($singleMatch.Success) { $singleMatch } else { $doubleMatch }
        $body = $match.Groups['body'].Value
        $body = [regex]::Replace($body, $managedBlockPattern, '').Trim()

        $raw = [regex]::Replace($raw, $devSinglePattern, '')
        $raw = [regex]::Replace($raw, $devDoublePattern, '')

        if (-not [string]::IsNullOrWhiteSpace($body)) {
            $dev = @"
developer_instructions = '''
$body
'''

"@
            $raw = $dev + $raw.TrimStart()
        }
    }

    Set-Content -LiteralPath $CodexConfigPath -Value $raw -Encoding UTF8
}

$notifyScript = Join-Path $CodexScriptsPath 'agent-session-memory-notify.ps1'
$recallScript = Join-Path $CodexScriptsPath 'agent-session-memory-recall.ps1'
Remove-Item -LiteralPath $notifyScript -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $recallScript -Force -ErrorAction SilentlyContinue

if ($RemoveMemoryRoot -and (Test-Path $MemoryRoot)) {
    Remove-Item -LiteralPath $MemoryRoot -Recurse -Force -ErrorAction SilentlyContinue
}

[Environment]::SetEnvironmentVariable('CODEX_AGENT_MEMORY_ROOT', $null, 'User')

if ($restoredFromBackup) {
    Write-Output "Restored config from backup: $($backups[0].FullName)"
}
else {
    Write-Output 'No backup found; removed managed memory config from current config.toml.'
}
Write-Output "Removed scripts from: $CodexScriptsPath"
if ($RemoveMemoryRoot) {
    Write-Output "Removed memory root: $MemoryRoot"
}
else {
    Write-Output "Kept memory root: $MemoryRoot"
}
Write-Output 'Done. Restart Codex CLI to apply changes.'
