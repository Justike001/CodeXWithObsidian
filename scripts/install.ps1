param(
    [string]$CodexConfigPath = "$env:USERPROFILE\.codex\config.toml",
    [string]$CodexScriptsPath = "$env:USERPROFILE\.codex\scripts",
    [string]$MemoryRoot = "$env:USERPROFILE\AgentSessionMemory",
    [switch]$ForceOverrideNotify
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

$notifyPattern = '(?ms)^\s*notify\s*=\s*\[[^\]]*?\]\s*(\r?\n)?'
$devSinglePattern = "(?ms)^\s*developer_instructions\s*=\s*'''(?<body>[\s\S]*?)'''\s*(\r?\n)?"
$devDoublePattern = '(?ms)^\s*developer_instructions\s*=\s*"""(?<body>[\s\S]*?)"""\s*(\r?\n)?'

$notifyScript = Join-Path $CodexScriptsPath 'agent-session-memory-notify.ps1'
$recallScript = Join-Path $CodexScriptsPath 'agent-session-memory-recall.ps1'

$notifyMatch = [regex]::Match($configRaw, $notifyPattern)
if ($notifyMatch.Success) {
    $existingNotify = $notifyMatch.Value
    if (($existingNotify -notmatch 'agent-session-memory-notify\.ps1') -and (-not $ForceOverrideNotify)) {
        throw 'Existing notify config detected. Install aborted to avoid overriding unrelated notify. Re-run with -ForceOverrideNotify if you want to replace it.'
    }
}

$existingDevBody = ''
$devSingleMatch = [regex]::Match($configRaw, $devSinglePattern)
$devDoubleMatch = [regex]::Match($configRaw, $devDoublePattern)
if ($devSingleMatch.Success) {
    $existingDevBody = $devSingleMatch.Groups['body'].Value
}
elseif ($devDoubleMatch.Success) {
    $existingDevBody = $devDoubleMatch.Groups['body'].Value
}

$managedStart = '# >>> AGENT_SESSION_MEMORY_MANAGED >>>'
$managedEnd = '# <<< AGENT_SESSION_MEMORY_MANAGED <<<'
$managedBlockPattern = "(?ms)\s*$([regex]::Escape($managedStart))[\s\S]*?$([regex]::Escape($managedEnd))\s*"
$existingDevBody = [regex]::Replace($existingDevBody, $managedBlockPattern, '')
$existingDevBody = $existingDevBody.Trim()

$notifyScriptToml = $notifyScript -replace '\\','\\\\'
$managedBlock = @"
$managedStart
Memory recall policy:
1) For each non-trivial user request, run this command once before answering:
C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -ExecutionPolicy Bypass -File $recallScript -Query "<latest user message>" -Limit 5
2) If relevant memories are returned, use them in the response.
3) Skip recall only for pure greetings.
$managedEnd
"@

if ([string]::IsNullOrWhiteSpace($existingDevBody)) {
    $finalDevBody = $managedBlock
}
else {
    $finalDevBody = $existingDevBody + "`n`n" + $managedBlock
}

$configBody = [regex]::Replace($configRaw, $notifyPattern, '')
$configBody = [regex]::Replace($configBody, $devSinglePattern, '')
$configBody = [regex]::Replace($configBody, $devDoublePattern, '')

$prefix = @"
notify = ['C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', '$notifyScriptToml']

developer_instructions = '''
$finalDevBody
'''

"@

$newConfig = $prefix + $configBody.TrimStart()
Set-Content -LiteralPath $CodexConfigPath -Value $newConfig -Encoding UTF8
[Environment]::SetEnvironmentVariable('CODEX_AGENT_MEMORY_ROOT', $MemoryRoot, 'User')

Write-Output "Installed scripts to: $CodexScriptsPath"
Write-Output "Memory root: $MemoryRoot"
Write-Output "Config backup: $backupPath"
Write-Output 'Done. Restart Codex CLI to apply changes.'
