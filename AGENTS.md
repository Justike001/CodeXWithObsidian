# AGENTS.md

Scope: entire repository.

## Goal
Help agents install, verify, and uninstall the Codex session-memory system on Windows.

## Standard workflow for agent tasks in this repo

1. **Install**
   - Run:
     - `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install.ps1`
   - If user needs custom locations, use installer parameters.

2. **Notify safety check**
   - If installer reports an existing unrelated `notify`, do **not** force override silently.
   - Ask user whether to keep existing notify or replace it.
   - Only use `-ForceOverrideNotify` after explicit user approval.

3. **Verify**
   - Confirm Codex config exists at `%USERPROFILE%\.codex\config.toml`.
   - Confirm `notify` references `agent-session-memory-notify.ps1`.
   - Confirm `developer_instructions` keeps existing content and contains managed block markers:
     - `# >>> AGENT_SESSION_MEMORY_MANAGED >>>`
     - `# <<< AGENT_SESSION_MEMORY_MANAGED <<<`

4. **Runtime test**
   - Run a minimal command:
     - `codex exec --skip-git-repo-check "reply OK"`
   - Confirm files appear under `%USERPROFILE%\AgentSessionMemory`.

5. **Uninstall**
   - Run:
     - `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1`
   - Optional full cleanup:
     - `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1 -RemoveMemoryRoot`

6. **Safety rules**
   - Do not remove unrelated config sections.
   - Always create/keep config backup before edits.
   - Keep scripts PowerShell 5 compatible unless user requests otherwise.

## Notes

- Memory root can be overridden with `CODEX_AGENT_MEMORY_ROOT` (User env var).
- This repo is Windows-first.
