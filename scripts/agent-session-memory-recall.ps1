param(
    [string]$Query,
    [int]$Limit = 5
)
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($Query)) {
    exit 0
}

$memoryRoot = $env:CODEX_AGENT_MEMORY_ROOT
if ([string]::IsNullOrWhiteSpace($memoryRoot)) {
    $memoryRoot = Join-Path $env:USERPROFILE 'AgentSessionMemory'
}

New-Item -ItemType Directory -Force -Path $memoryRoot | Out-Null
$recallFile = Join-Path $memoryRoot 'last-recall.md'
$files = Get-ChildItem -Path $memoryRoot -Filter 'sessionmemory-*.md' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending

if (-not $files) {
    $empty = @"
---
title: Last Recall
query: $Query
time: $(Get-Date -Format s)
---

# Last Recall

No memory found.
"@
    Set-Content -LiteralPath $recallFile -Value $empty -Encoding UTF8
    Write-Output 'No memory found.'
    exit 0
}

$terms = $Query -split '\s+' | Where-Object { $_.Trim().Length -ge 2 } | Select-Object -First 8
if (-not $terms) { $terms = @($Query) }
$pattern = ($terms | ForEach-Object { [regex]::Escape($_) }) -join '|'

$results = @()
foreach ($file in $files) {
    $hits = Select-String -Path $file.FullName -Pattern $pattern -CaseSensitive:$false -ErrorAction SilentlyContinue
    if ($hits) {
        $score = $hits.Count
        $snippet = ($hits[0].Line.Trim())
        $results += [PSCustomObject]@{
            File = $file
            Score = $score
            Snippet = $snippet
        }
    }
}

$top = $results |
    Sort-Object -Property @(
        @{ Expression = 'Score'; Descending = $true },
        @{ Expression = { $_.File.LastWriteTime }; Descending = $true }
    ) |
    Select-Object -First $Limit

if (-not $top) {
    $empty = @"
---
title: Last Recall
query: $Query
time: $(Get-Date -Format s)
---

# Last Recall

No relevant memory found.
"@
    Set-Content -LiteralPath $recallFile -Value $empty -Encoding UTF8
    Write-Output 'No relevant memory found.'
    exit 0
}

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('---')
$lines.Add('title: Last Recall')
$lines.Add("query: $Query")
$lines.Add("time: $(Get-Date -Format s)")
$lines.Add('tags:')
$lines.Add('  - agent/recall')
$lines.Add('---')
$lines.Add('')
$lines.Add('# Last Recall')
$lines.Add('')

foreach ($item in $top) {
    $base = [System.IO.Path]::GetFileNameWithoutExtension($item.File.Name)
    $lines.Add("- [[$base]] (score=$($item.Score))")
    $lines.Add("  - snippet: $($item.Snippet)")
}

Set-Content -LiteralPath $recallFile -Value $lines -Encoding UTF8

Write-Output "Recall query: $Query"
foreach ($item in $top) {
    Write-Output ("- {0} | score={1} | {2}" -f $item.File.Name, $item.Score, $item.Snippet)
}
