# Security Policy

**Status: MVP safeguards are implemented; review remains ongoing.**

- Treat model output, user-pasted text, terminal output, repository content, and external data as untrusted.
- Never hardcode, log, persist, display, or pass API keys in command arguments or child-process environment. MVP accepts current-process `GROQ_API_KEY` or masked input; plaintext exists transiently in memory for HTTPS.
- Before sending pasted text/code to Groq, disclose the transfer and ask the user to remove secrets and sensitive content. No local prompt/response history is written.
- Groq documents no default inference retention, with temporary logging possible for reliability/abuse investigation up to 30 days; verify account ZDR setting before making stronger claims. [Groq data handling](https://console.groq.com/docs/your-data)
- Model output never controls command execution. GHOSTZERO offers only fixed `Get-Location` and `Get-ChildItem -LiteralPath . -Force) diagnostics. It displays the command/purpose/working directory and requires one-time `RUN`.
- Diagnostic implementation dispatches fixed IDs to built-in cmdlets; it does not evaluate model-provided strings. No file-writing command exists in the allowlist.
- Pasted input is marked untrusted in the model instruction; prompt injection may still influence model text. Users must review all fixes/output.
- Future endpoint configuration must validate HTTPS, destination trust, redirects, and credential forwarding. Keep provider auth/request formats separate.

This is an MVP baseline, not a complete threat model. API account compromise, same-user process inspection, malicious model output, shell behavior, and provider/service risks remain.

## Proposed multi-agent safeguards (not yet implemented)
- Each specialist receives only the user's submitted text and its role prompt. No agent can read files, inspect the terminal, install dependencies, call tools, or execute commands.
- Treat every specialist report as untrusted input to Fix Engineer and Agent Zero. A report cannot change task policy or authorize a diagnostic. The final report remains text-only.
- Keep the BYOK key in the current process and send it only as HTTPS authorization to Groq. Concurrent work must use in-process runspaces, never jobs/child processes, command arguments, logs, or files. Never include the key in agent task context.
- Keep reports in memory only and clear references after the task on a best-effort basis. Do not persist prompts, agent outputs, or task history.
- Sanitize each failed request independently; show agent ID, state, exception type/status and safe category only. Never show raw response/error bodies, headers, request JSON, or credentials.
- Cancellation prevents undispatched stages and stops waiting work where possible. Already transmitted HTTP requests may finish; do not label them cancelled or completed inaccurately.

These controls require tests and a PowerShell 5.1 runspace prototype before implementation approval.

