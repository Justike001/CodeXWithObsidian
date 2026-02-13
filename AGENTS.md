# AGENTS.md

Scope: entire repository.

## Goal
Help agents install and verify the Codex session-memory system on Windows.

## Standard workflow for agent tasks in this repo

1. **Install**
   - Run:
     - `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1`
   - If user needs custom locations, use installer parameters.

2. **Verify**
   - Confirm Codex config exists at `%USERPROFILE%\.codex\config.toml`.
   - Confirm `notify` references `agent-session-memory-notify.ps1`.
   - Confirm `developer_instructions` references `agent-session-memory-recall.ps1`.

3. **Runtime test**
   - Run a minimal command:
     - `codex exec --skip-git-repo-check "reply OK"`
   - Confirm files appear under `%USERPROFILE%\AgentSessionMemory`.

4. **Safety rules**
   - Do not remove unrelated config sections.
   - Always create/keep config backup before edits.
   - Keep scripts PowerShell 5 compatible unless user requests otherwise.

## Notes

- Memory root can be overridden with `CODEX_AGENT_MEMORY_ROOT` (User env var).
- This repo is Windows-first.
