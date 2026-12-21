# Product Requirements

**Status:** The PowerShell 5.1 troubleshooting MVP, Agent Orchestration Prototype, local read-only Phase 2.1 filesystem adapter, and Phase 3 GHOST read-only model/tool loop are implemented. Live Groq tool-calling behavior and interactive Ctrl+C cancellation remain unverified.

## MVP
A Windows PowerShell 5.1 CLI accepts pasted terminal error text and optional user-provided code, requests an AI explanation from Groq, and displays suggestions without changing files.

### Provider and API
- Groq is the first and only MVP provider.
- Use the direct HTTPS Chat Completions API at `https://api.groq.com/openai/v1/chat/completions`, via built-in PowerShell commands. No SDK/dependencies.
- Model: `openai/gpt-oss-120b`; verify access using the user's own key when available.
- Use Bearer auth, JSON messages, and non-streaming responses. Troubleshooting mode does not enable tools or server-side code execution; Phase 3's separate GHOST mode sends only client-side read-only tool definitions.
- Keep provider-specific request/response mapping behind a small adapter boundary.

### BYOK
Use the current-process `GROQ_API_KEY` or a masked key prompt. Never hardcode, log, persist, place in command arguments, or pass to child processes. Key material is transient plaintext in memory for HTTPS only; clear references after use.

### Input and response
- User types/pastes an error and optional related code; terminate multiline input with `:done`.
- No automatic terminal capture, workspace scan, or source-file reads.
- Display an error explanation, root cause (or state that it is undetermined), likely causes as hypotheses, recommended fixes, and an optional corrected snippet/code diff as text. Identify language/tool context only when the supplied evidence supports it. Never modify files.
- Handle empty/oversized input and unexpected API response shapes with clear, sanitized messages; preserve multiline input and response content.
- Treat pasted material and model output as untrusted.

### Diagnostics
The AI cannot execute or generate executable commands for GHOSTZERO. Offer only these fixed read-only diagnostics:
1. `Get-Location` — show current working directory.
2. `Get-ChildItem -LiteralPath . -Force` — list current-directory entries.

Before either runs, display the exact command, purpose, and working directory. Ask for `RUN` to approve that one command once; any other input cancels. Show output. No file-writing or arbitrary commands.

### Data handling
Before first request, disclose that pasted content is sent to Groq and ask users to remove secrets/sensitive data. Do not keep local prompts, responses, or history. Groq documents no default inference data retention, with temporary reliability/abuse logs possible for up to 30 days; do not promise zero retention unless the user's setting is verified. [Groq data handling](https://console.groq.com/docs/your-data)

## Future public-user provider direction
Public users should be able to configure their preferred supported provider and supply their own key. A provider configuration should distinguish provider ID, HTTPS endpoint, model, authentication scheme/header, secret reference, API format, and request/response adapter. Do not assume API formats match. Multiple providers, provider picker, and arbitrary endpoints are future work.

## Demo path
Paste a missing `settings.json` error and the line `$config = Get-Content .\settings.json | ConvertFrom-Json`, ending with `:done`. Review the explanation, likely causes, and text-only guard suggestion. Optionally approve the fixed directory listing to check whether the file exists. No file changes or further actions occur.

## Excluded from the current single-request MVP
Desktop, database, Docker, local LLM, multi-agent, file editing, automatic terminal capture, persistent history, Git automation, SDKs, and additional MVP providers.

## Approved coding-agent architecture

This is the approved architecture. The Phase 2 and Phase 3 sections below identify which parts are implemented; later capabilities remain planned. Keep the existing PowerShell 5.1, direct Groq integration, BYOK handling, troubleshooting MVP, and Agent Orchestration Prototype as the foundation and regression baseline.

- **GHOST:** user-facing terminal coding agent. It reasons over the request and bounded project context and requests structured tool actions.
- **AGENTZERO:** deterministic task-state and policy controller. It validates every request and owns task limits, permissions, approvals, cancellation, and truthful results. It makes no model call of its own.
- **Filesystem Adapter:** accesses only an explicitly selected workspace, with bounded listing, search, and text reads.
- **Tool Broker:** validates tool schemas and permissions and mediates every side effect.
- **Edit Engine:** produces diffs and applies only explicitly approved edits, with verified recovery and truthful partial-failure reporting.
- **Verification Engine:** runs approved test/build processes and returns bounded, untrusted output to GHOST.
- **Skills:** user-selected, reviewed, local instruction-only bundles. They cannot grant permissions or execute code.
- **Specialist Agents:** future extension for independent engineering subtasks, only after the single-agent workflow works. Existing troubleshooting specialists remain a separate implemented capability and are not coding-agent workers.

### Phase 2 implementation status
The local read-only Filesystem Adapter and Phase 2.1 handle-based workspace hardening are implemented in `ghostzero.filesystem.ps1` and loaded by `ghostzero.ps1`. It exposes explicit workspace selection, bounded listing, eligible file reads, and literal text search. It supports fixed local NTFS volumes only and uses a pinned workspace directory handle plus handle-relative child traversal; it has no path-based fallback. Directory/file exclusions and context/action budgets are enforced locally; see `SYSTEM_ARCHITECTURE.md` and `CURRENT_STATUS.md`.

### Phase 3 implementation status
The default CLI flow selects a workspace, explains that user task text and selected tool results will be sent to Groq, and requires exact `SEND` approval before requesting the BYOK key or calling the model. The Groq adapter supports structured tool calls while retaining `Invoke-GroqAnalysis` for the troubleshooting MVP and orchestration prototype. GHOST can call only the existing list/read/search adapter functions. AGENTZERO validates tool identifiers, names, exact JSON argument schemas/types, relative paths, budgets, and state transitions; it returns adapter results to GHOST for further model reasoning. There are no automatic retries.

Implemented task ceilings: eight Groq model requests, eight filesystem actions, 12,000-token approximate serialized input limit (also capped at 48,000 JSON characters), and 1,800 output tokens per request. Filesystem-level limits and exclusions remain unchanged. The loop has no file editing, file creation/deletion, shell or process execution, test/build execution, dependency installation, Git automation, skills, or specialist coding agents. The troubleshooting interface remains available with `-Mode Troubleshoot`.

Phase 3 automated tests use mocked transport and do not require a live Groq key. Live API behavior remains opt-in and unverified.

### Workspace and filesystem limits
The user explicitly selects the project directory for each task. In the implemented adapter, qualify a fixed local NTFS volume, open the volume root, and pin the selected workspace directory by handle and file identity for the task. Accept only relative request paths; traverse one component at a time relative to validated parent handles. Reject traversal, symlinks, junctions/reparse points, and files with multiple hard links; compare opened child identities against enumerated identities. Fail closed on unsupported volumes, native errors, and identity mismatches. Do not claim snapshot consistency for concurrent in-place writes or protection against privileged filesystem interference.

Approved initial limits: 200 entries per directory listing; maximum requested listing depth 3; 1 MiB per file; 16 KiB of extracted text per file; 20 files and 48,000 characters of project context per model request. Reserve no more than 12,000 estimated input tokens and 2,000 output tokens per request. Character-based token estimates are approximate; stop and ask to narrow context when a limit is reached. Exclude VCS metadata, dependency/generated directories, binaries, and common credential-file names by default. Never send credentials or private keys to Groq.

### Tool permissions and execution
- Within the selected workspace, bounded directory listing, search, and eligible text-file reads may run automatically after the user authorizes the workspace and is told that submitted context is sent to Groq.
- GHOST may propose a patch or a process invocation. Show the complete diff or exact executable, argument list, working directory, and known effects for explicit per-action approval.
- Execute approved processes as structured executable-plus-arguments requests through the process API, with no shell intermediary. Do not evaluate model-generated command strings, use `Invoke-Expression`, or run hidden/background commands.
- Never execute unapproved model output, privilege elevation, arbitrary downloads/network actions, dependency installation, or system configuration changes. Skills do not alter this policy.

### Editing, verification, and recovery
Generate and display unified diffs. Hash target contents before approval; re-read and compare immediately before application, aborting on concurrent changes. Stage all target files and recovery copies before applying. Apply each replacement atomically where possible; verify resulting content. If any file fails, attempt rollback and verify restored hashes. Report the actual state per file; never claim full rollback without verification. Retain bounded recovery snapshots outside the repository (initial cap: 100 MiB, seven days). Cancellation before commit discards staging; during commit it must finish rollback or report a recoverable partial state.

Run each test/build process only after explicit approval of its exact structured invocation. Limit process output and duration; return output to GHOST as untrusted data. Do not claim verification succeeded unless the process result supports it.

### Agent loop and resource budgets
`User Request → GHOST → structured Tool Request → AGENTZERO validation/state transition → Tool Broker → Tool Result → GHOST → Final Response`

Hard ceiling: eight model calls per task, not a target. No automatic retries or unnecessary agent calls. Initial caps are eight read/search actions, five files per edit transaction, and three approved process runs per task. Keep context relevant and bounded, avoid duplicate tool output, and stop safely on malformed requests, policy violations, exhausted budgets, provider failure, or cancellation. The existing troubleshooting orchestration retains its implemented four-request maximum and is documented separately.

### Skills and security
Skills use a local `skill.json` manifest and `instructions.md`, parsed with built-in PowerShell/.NET facilities. Only explicitly selected, reviewed instruction files load; each is limited to 16 KiB. No executable hooks or permission declarations are allowed. Treat repository, skill, model, and process output as untrusted; prompt injection cannot change AGENTZERO policy. Keep BYOK secrets out of prompts, skills, logs, files, and child-process environments. Keep task content in memory except bounded recovery snapshots.

## Data handling and preserved MVP behavior
The existing troubleshooting MVP continues to disclose that pasted content is sent to Groq, request users to remove sensitive content, and keep no prompt/response history. Its fixed read-only diagnostic allowlist and one-time `RUN` approval remain unchanged. The GHOST model/tool loop is implemented as a read-only project inspector. Editing, process execution, verification, skills, and coding-specialist agents remain unimplemented and must not be described as available.

