param(
    [string]$CodexConfigPath = "$env:USERPROFILE\.codex\config.toml",
    [string]$CodexScriptsPath = "$env:USERPROFILE\.codex\scripts",
    [string]$MemoryRoot = "$env:USERPROFILE\AgentSessionMemory"
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $CodexConfigPath)) {
    throw "config.toml not found: $CodexConfigPath"
}

$sourceRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$notifySource = Join-Path $sourceRoot 'agent-session-memory-notify.ps1'
$recallSource = Join-Path $sourceRoot 'agent-session-memory-recall.ps1'

New-Item -ItemType Directory -Force -Path $CodexScriptsPath,$MemoryRoot | Out-Null
Copy-Item -LiteralPath $notifySource -Destination (Join-Path $CodexScriptsPath 'agent-session-memory-notify.ps1') -Force
Copy-Item -LiteralPath $recallSource -Destination (Join-Path $CodexScriptsPath 'agent-session-memory-recall.ps1') -Force

$configRaw = Get-Content -LiteralPath $CodexConfigPath -Raw
$backupPath = "$CodexConfigPath.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Set-Content -LiteralPath $backupPath -Value $configRaw -Encoding UTF8

$configRaw = [regex]::Replace($configRaw, '(?m)^notify\s*=\s*\[[^\]]*\]\s*\r?\n', '')
$configRaw = [regex]::Replace($configRaw, "(?ms)^developer_instructions\s*=\s*'''[\s\S]*?'''\s*\r?\n?", '')
$configRaw = [regex]::Replace($configRaw, '(?ms)^developer_instructions\s*=\s*"""[\s\S]*?"""\s*\r?\n?', '')

$notifyScript = Join-Path $CodexScriptsPath 'agent-session-memory-notify.ps1'
$recallScript = Join-Path $CodexScriptsPath 'agent-session-memory-recall.ps1'

$prefix = @"
notify = ['C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '$($notifyScript -replace '\\','\\\\')']

developer_instructions = '''
Memory recall policy:
1) For each non-trivial user request, run this command once before answering:
C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe -NoProfile -ExecutionPolicy Bypass -File $($recallScript -replace '\\','\\\\') -Query "<latest user message>" -Limit 5
2) If relevant memories are returned, use them in the response.
3) Skip recall only for pure greetings.
'''

"@

$newConfig = $prefix + $configRaw.TrimStart()
Set-Content -LiteralPath $CodexConfigPath -Value $newConfig -Encoding UTF8
[Environment]::SetEnvironmentVariable('CODEX_AGENT_MEMORY_ROOT', $MemoryRoot, 'User')

Write-Output "Installed scripts to: $CodexScriptsPath"
Write-Output "Memory root: $MemoryRoot"
Write-Output "Config backup: $backupPath"
Write-Output 'Done. Restart Codex CLI to apply changes.'
