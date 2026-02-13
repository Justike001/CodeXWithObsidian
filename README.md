# Codex + Obsidian-style Session Memory

This repo provides a portable setup for **Codex automatic session memory + recall** on Windows.

## What it does

- Creates one timestamped file per Codex session:
  - `sessionmemory-YYYYMMDD-HHMMSS-sessionid.md`
- Appends later turns of the same session to the same file.
- Runs recall before non-trivial answers via `developer_instructions`.
- Writes latest recall result to `last-recall.md`.

## Repository files

- `scripts/agent-session-memory-notify.ps1`
- `scripts/agent-session-memory-recall.ps1`
- `scripts/install.ps1`
- `AGENTS.md` (instructions for coding agents)

## Prerequisites

- Windows PowerShell 5+ (or PowerShell 7+)
- Codex CLI installed and usable (`codex --version`)
- You have run `codex` at least once (so `~/.codex/config.toml` exists)

## Install on a new computer

### 1) Clone

```powershell
git clone https://github.com/Justike001/CodeXWithObsidian.git
cd .\CodeXWithObsidian
```

### 2) Run installer

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

This installer will:

- copy scripts to `~/.codex/scripts`
- back up `~/.codex/config.toml`
- preserve existing `developer_instructions` and append a managed memory block
- set user env var `CODEX_AGENT_MEMORY_ROOT` (default `~\AgentSessionMemory`)

### 3) Restart Codex`r`n`r`nClose and reopen Codex CLI.`r`n`r`n### Notify safety behavior

- If your config already has an unrelated `notify`, installer **aborts** to avoid silent override.
- To intentionally replace existing `notify`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 -ForceOverrideNotify
```

## Optional custom paths

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 `
  -CodexConfigPath "$env:USERPROFILE\.codex\config.toml" `
  -CodexScriptsPath "$env:USERPROFILE\.codex\scripts" `
  -MemoryRoot "$env:USERPROFILE\AgentSessionMemory"
```

## Verify installation

```powershell
codex exec --skip-git-repo-check "reply OK"
Get-ChildItem "$env:USERPROFILE\AgentSessionMemory" -Filter "sessionmemory-*.md"
Get-Content "$env:USERPROFILE\AgentSessionMemory\last-recall.md"
```

## Open in Obsidian

Open this folder as a vault root:

```text
%USERPROFILE%\AgentSessionMemory
```

## Troubleshooting

- If `config.toml` does not exist, run `codex` once, then rerun install.
- If notify/recall seems inactive, restart terminal + Codex.
- Installer creates a backup: `config.toml.bak-YYYYMMDD-HHMMSS`.

## Uninstall (manual quick rollback)

1. Restore latest backup `~/.codex/config.toml.bak-*` to `~/.codex/config.toml`.
2. Optionally delete `~/.codex/scripts/agent-session-memory-*.ps1`.
3. Optionally remove `%USERPROFILE%\AgentSessionMemory`.

