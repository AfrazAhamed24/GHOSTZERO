# Security Policy

**Status:** Existing troubleshooting safeguards are implemented. The coding-agent security architecture is approved but not implemented; do not treat these requirements as available runtime controls yet.

- Treat model output, user-pasted text, terminal output, repository content, and external data as untrusted.
- Never hardcode, log, persist, display, or pass API keys in command arguments or child-process environment. MVP accepts current-process `GROQ_API_KEY` or masked input; plaintext exists transiently in memory for HTTPS.
- Before sending pasted text/code to Groq, disclose the transfer and ask the user to remove secrets and sensitive content. No local prompt/response history is written.
- Groq documents no default inference retention, with temporary logging possible for reliability/abuse investigation up to 30 days; verify account ZDR setting before making stronger claims. [Groq data handling](https://console.groq.com/docs/your-data)
- Model output never controls command execution. GHOSTZERO offers only fixed `Get-Location` and `Get-ChildItem -LiteralPath . -Force) diagnostics. It displays the command/purpose/working directory and requires one-time `RUN`.
- Diagnostic implementation dispatches fixed IDs to built-in cmdlets; it does not evaluate model-provided strings. No file-writing command exists in the allowlist.
- Pasted input is marked untrusted in the model instruction; prompt injection may still influence model text. Users must review all fixes/output.
- Future endpoint configuration must validate HTTPS, destination trust, redirects, and credential forwarding. Keep provider auth/request formats separate.

This is an MVP baseline, not a complete threat model. API account compromise, same-user process inspection, malicious model output, shell behavior, and provider/service risks remain.

## Approved coding-agent controls (planned, not implemented)

- **Workspace boundary:** require explicit workspace selection; canonicalize root and candidate paths with Windows semantics; reject traversal and reparse points (symlinks/junctions) at every path component; revalidate immediately before access. Fail closed when containment cannot be verified.
- **Bounded reads:** initially cap directory listings at 200 entries/depth 3; files at 1 MiB, extracted text at 16 KiB per file; 20 files and 48,000 context characters per request; estimated prompt at 12,000 input tokens and completion at 2,000 tokens. Do not read VCS/dependency/generated/binary content or common credential-file names automatically. Never send credentials/private keys to Groq.
- **Untrusted input:** repository files, skills, tool results, terminal output, and model-generated requests are data, not policy. Prompt injection cannot alter AGENTZERO rules, grant permissions, or approve an action.
- **Broker-only actions:** validate structured tool requests against schemas and workspace scope. Reads are bounded and automatic only after workspace authorization and Groq data disclosure. Edits and processes require separate explicit approvals showing the complete diff or exact executable, arguments, working directory, and known effects.
- **No shell mediation:** invoke approved processes as executable plus arguments through the process API, without a shell intermediary. Never execute generated command strings, use `Invoke-Expression`, or run hidden/background actions. Do not pass BYOK secrets to child processes.
- **Edit recovery:** compare hashes after approval and immediately before write; abort on concurrent change. Stage all targets and snapshots, use atomic replacement where possible, verify content, and attempt verified rollback on failure. Report per-file partial states truthfully. Store bounded recovery copies outside the repository (initial limit 100 MiB/seven days); do not store prompts or credentials.
- **Cancellation and budgets:** cancellation blocks undispatched requests and unapproved actions; during commit, finish rollback or report recoverable partial state. Eight model calls is a hard per-task ceiling, not a target. No automatic retries or unnecessary agent calls. Initial limits also include eight read/search actions, five files per edit transaction, and three approved process runs.
- **Skills:** only explicitly selected, reviewed instruction-only files load (16 KiB each initially). No executable hooks or permission declarations; skills cannot expand tool access.

These are approved requirements for future implementation, not evidence that current code enforces them. Retain the current no-file-access/no-command-execution boundary until the broker and tests are implemented.

