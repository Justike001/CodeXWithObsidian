# Codex + Obsidian-style Session Memory

This repo provides a minimal, portable setup for **Codex automatic session memory + recall**.

## What it does

- Writes each Codex session into `AgentSessionMemory/sessionmemory-YYYYMMDD-HHMMSS-sessionid.md`.
- Appends later turns of the same session to the same file.
- Runs a recall step before non-trivial answers (via `developer_instructions`).
- Writes latest recall result to `AgentSessionMemory/last-recall.md`.

## Files

- `scripts/agent-session-memory-notify.ps1`
- `scripts/agent-session-memory-recall.ps1`
- `scripts/install.ps1`

## Quick install (Windows PowerShell)

```powershell
cd <this-repo>
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

## Optional parameters

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1 \
  -CodexConfigPath "$env:USERPROFILE\.codex\config.toml" \
  -CodexScriptsPath "$env:USERPROFILE\.codex\scripts" \
  -MemoryRoot "$env:USERPROFILE\AgentSessionMemory"
```

## After install

1. Restart `codex`.
2. Run a quick test prompt.
3. Check generated notes in `AgentSessionMemory`.

## Notes

- `notify` triggers on `agent-turn-complete`.
- The scripts are PowerShell 5 compatible.
- You can open `AgentSessionMemory` as an Obsidian vault folder directly.
