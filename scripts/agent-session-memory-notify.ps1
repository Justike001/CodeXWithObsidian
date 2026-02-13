param([string]$NotificationJson)
$ErrorActionPreference = 'Stop'

function Get-FieldValue {
    param($Object, [string[]]$Names)
    foreach ($name in $Names) {
        if ($null -ne $Object.PSObject.Properties[$name]) {
            $value = $Object.$name
            if ($null -ne $value -and "$value" -ne '') {
                return $value
            }
        }
    }
    return $null
}

function Get-MemoryRoot {
    $root = $env:CODEX_AGENT_MEMORY_ROOT
    if ([string]::IsNullOrWhiteSpace($root)) {
        $root = Join-Path $env:USERPROFILE 'AgentSessionMemory'
    }
    return $root
}

function Write-Log {
    param([string]$Message)
    try {
        $memoryRoot = Get-MemoryRoot
        $metaRoot = Join-Path $memoryRoot '.meta'
        New-Item -ItemType Directory -Force -Path $metaRoot | Out-Null
        $logFile = Join-Path $metaRoot 'notify.log'
        Add-Content -LiteralPath $logFile -Value "$(Get-Date -Format s) $Message" -Encoding UTF8
    }
    catch { }
}

try {
    if ([string]::IsNullOrWhiteSpace($NotificationJson) -and $args.Count -gt 0) {
        $NotificationJson = $args[0]
    }
    if ([string]::IsNullOrWhiteSpace($NotificationJson)) {
        $stdinText = [Console]::In.ReadToEnd()
        if (-not [string]::IsNullOrWhiteSpace($stdinText)) {
            $NotificationJson = $stdinText
        }
    }
    if ([string]::IsNullOrWhiteSpace($NotificationJson)) {
        Write-Log 'skip: empty notification payload'
        exit 0
    }

    $payload = $NotificationJson | ConvertFrom-Json
    $eventType = Get-FieldValue -Object $payload -Names @('type', 'event', 'hook_event_name')
    if ($eventType -ne 'agent-turn-complete') {
        Write-Log "skip: event=$eventType"
        exit 0
    }

    $memoryRoot = Get-MemoryRoot
    $metaRoot = Join-Path $memoryRoot '.meta'
    $mapRoot = Join-Path $metaRoot 'session-map'
    $indexFile = Join-Path $memoryRoot 'Index.md'
    New-Item -ItemType Directory -Force -Path $memoryRoot,$metaRoot,$mapRoot | Out-Null

    $sessionId = Get-FieldValue -Object $payload -Names @('session_id', 'session-id', 'sessionId')
    if ([string]::IsNullOrWhiteSpace($sessionId)) { $sessionId = 'default-session' }
    $safeSessionId = ($sessionId -replace '[^a-zA-Z0-9_-]', '_')

    $turnId = Get-FieldValue -Object $payload -Names @('turn_id', 'turn-id', 'turnId')
    if ([string]::IsNullOrWhiteSpace($turnId)) { $turnId = '0' }

    $cwd = Get-FieldValue -Object $payload -Names @('cwd')
    if ([string]::IsNullOrWhiteSpace($cwd)) { $cwd = (Get-Location).Path }

    $inputMessages = Get-FieldValue -Object $payload -Names @('input_messages', 'input-messages')
    if ($inputMessages -is [string]) { $inputMessages = @($inputMessages) }
    if ($null -eq $inputMessages) { $inputMessages = @() }

    $userText = (($inputMessages | ForEach-Object { "$_".Trim() }) -join "`n")
    if ([string]::IsNullOrWhiteSpace($userText)) { $userText = '(empty)' }

    $assistantText = Get-FieldValue -Object $payload -Names @('last_assistant_message', 'last-assistant-message')
    if ([string]::IsNullOrWhiteSpace($assistantText)) { $assistantText = '(empty)' }

    $mapFile = Join-Path $mapRoot ("$safeSessionId.txt")
    $isFirstTurn = ("$turnId" -eq '0')

    $sessionFileName = $null
    if ((Test-Path $mapFile) -and (-not $isFirstTurn)) {
        $sessionFileName = (Get-Content -LiteralPath $mapFile -Raw).Trim()
    }

    if ([string]::IsNullOrWhiteSpace($sessionFileName)) {
        $timestampForName = Get-Date -Format 'yyyyMMdd-HHmmss'
        $sessionFileName = "sessionmemory-$timestampForName-$safeSessionId.md"
        Set-Content -LiteralPath $mapFile -Value $sessionFileName -Encoding UTF8
    }

    $sessionFile = Join-Path $memoryRoot $sessionFileName

    if (-not (Test-Path $sessionFile)) {
        $header = @"
---
type: agent-session-memory
session_id: $sessionId
created: $(Get-Date -Format s)
tags:
  - agent/memory
  - codex/session
---

# Session Memory
- session_id: $sessionId
- file: $sessionFileName
"@
        Set-Content -LiteralPath $sessionFile -Value $header -Encoding UTF8
    }

    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = @"

## Turn $turnId - $timestamp
### User
$userText

### Assistant
$assistantText

### Context
- cwd: $cwd

---
"@
    Add-Content -LiteralPath $sessionFile -Value $entry -Encoding UTF8

    if (-not (Test-Path $indexFile)) {
        $indexHeader = @"
---
title: Agent Session Memory Index
created: $(Get-Date -Format s)
tags:
  - agent/memory
---

# Agent Session Memory Index

## Session Files
"@
        Set-Content -LiteralPath $indexFile -Value $indexHeader -Encoding UTF8
    }

    $indexRaw = Get-Content -LiteralPath $indexFile -Raw
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($sessionFileName)
    $linkLine = "- [[$baseName]]"
    if ($indexRaw -notmatch [regex]::Escape($linkLine)) {
        Add-Content -LiteralPath $indexFile -Value $linkLine -Encoding UTF8
    }

    Write-Log "ok: wrote $sessionFileName turn=$turnId session=$safeSessionId"
}
catch {
    Write-Log ("error: " + $_.Exception.Message)
    exit 0
}
