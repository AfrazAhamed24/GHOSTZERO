# Product Requirements

**Status:** Phases 1–4 are implemented in the optional PowerShell 5.1 standalone reference runtime. GHOSTZERO's primary product is a portable orchestration Skill; Phase 6.1 provides the repository-level Codex Skill and capability contract, and Phase 7.1's decision workflow is implemented there. Phase 7.2 benchmarking is incomplete; the Phase 7.2R recovery runner is experimental and unsafe for routine execution. Phase 5 verification infrastructure is deferred. Native parallel delegation, live Groq behavior, and interactive Ctrl+C cancellation remain unverified.

## MVP
A Windows PowerShell 5.1 CLI accepts pasted terminal error text and optional user-provided code, requests an AI explanation from Groq, and displays suggestions without changing files.

### Provider and API
- Groq is the first and only MVP provider.
- Use the direct HTTPS Chat Completions API at `https://api.groq.com/openai/v1/chat/completions`, via built-in PowerShell commands. No SDK/dependencies.
- Model: `openai/gpt-oss-120b`; verify access using the user's own key when available.
- Use Bearer auth, JSON messages, and non-streaming responses. Troubleshooting mode does not enable tools or server-side code execution; Phase 3 introduced client-side inspection tools, and Phase 4 adds a separate user-approved edit proposal tool.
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

This is the approved product direction. The Phase 1–4 runtime remains a reference and optional standalone mode, not the primary product. The primary product is a portable GHOST orchestration Skill for existing coding agents. The host agent uses its native project, editing, command, test, and sub-agent capabilities; GHOST improves decisions and workflow without duplicating them.

- **GHOST:** portable orchestration Skill that helps the host agent understand requests, assess complexity/dependencies, plan work, control context and budgets, avoid duplication, coordinate supported delegation, and integrate results.
- **Host coding agent:** remains responsible for development and applies its native permissions and capabilities for inspection, edits, commands, tests, and sub-agent delegation.
- **Host adapters:** planned, host-specific capability detection and mappings to native delegation/execution. If a capability is unavailable, use an honest sequential fallback; never simulate parallel agents.
- **AGENTZERO:** lightweight deterministic orchestration component for task/dependency state, applicable policies, context/budget tracking, coordination, and result tracking. It is not mandatory for basic Skill use that the host can handle directly. Where the standalone runtime owns execution, AGENTZERO enforces that environment's policies.
- **Standalone Filesystem Adapter, Tool Broker, and Edit Engine:** implemented reference-runtime components. Preserve their workspace bounds, explicit approvals, recovery, and truthful partial-failure reporting; do not require the host Skill to replace native host tools with them.
- **Verification:** use host-native verification in Skill integrations. Optional standalone Phase 5 infrastructure is deferred until a concrete need justifies it.
- **GHOST Skill:** initial Codex implementation at `.agents/skills/ghost/SKILL.md`; it provides portable, reviewed orchestration guidance and a capability snapshot contract. It cannot grant permissions or execute code itself. Other host adapters remain planned.
- **Delegation:** use the host's native sub-agent capability only when GHOST's assessment finds delegation worthwhile and the host supports it. Existing troubleshooting specialists are a separate implemented legacy/prototype capability, not the target coding-agent architecture.

### Phase 2 implementation status
The local read-only Filesystem Adapter and Phase 2.1 handle-based workspace hardening are implemented in `ghostzero.filesystem.ps1` and loaded by `ghostzero.ps1`. It exposes explicit workspace selection, bounded listing, eligible file reads, and literal text search. It supports fixed local NTFS volumes only and uses a pinned workspace directory handle plus handle-relative child traversal; it has no path-based fallback. Directory/file exclusions and context/action budgets are enforced locally; see `SYSTEM_ARCHITECTURE.md` and `CURRENT_STATUS.md`.

### Phase 3 implementation status
The default CLI flow selects a workspace, explains that user task text and selected tool results will be sent to Groq, and requires exact `SEND` approval before requesting the BYOK key or calling the model. The Groq adapter supports structured tool calls while retaining `Invoke-GroqAnalysis` for the troubleshooting MVP and orchestration prototype. Phase 3 initially enabled list/read/search; Phase 4 adds the validated `propose_edit` tool. AGENTZERO validates tool identifiers, names, exact JSON argument schemas/types, relative paths, budgets, and state transitions; it returns adapter results to GHOST for further reasoning. There are no automatic retries.

Implemented standalone task ceilings: eight Groq model requests, eight total tool actions (inspection or edit), 12,000-token approximate serialized input limit (also capped at 48,000 JSON characters), and 1,800 output tokens per request. Filesystem-level read/search limits and exclusions remain unchanged. Phase 4 editing is limited to approved text-file replacements; deletion, shell or process execution, test/build execution, dependency installation, Git automation, portable GHOST Skill integration, and coding-agent delegation are not implemented in the standalone runtime. The troubleshooting interface remains available with `-Mode Troubleshoot`.

Phase 3 automated tests use mocked transport and do not require a live Groq key. Live API behavior remains opt-in and unverified.

### Phase 4 implementation status — controlled code editing
GHOST exposes `propose_edit`, allowing one to five eligible existing or new text files to be proposed as complete replacements. AGENTZERO validates the exact change schema, unique workspace-relative paths, exclusions, sensitive filenames/content, and per-file text limits before dispatch. The filesystem adapter reads targets through pinned parent handles, rejects reparse points and multiply hard-linked files, preserves supported existing UTF-8/UTF-16 BOM encodings, and uses UTF-8 without BOM for new files.

Before any workspace change, GHOSTZERO displays the complete diff locally and requires the exact input `APPLY` for that transaction. Decline, missing approval, cancellation, invalid targets, and recovery preparation failures do not authorize a write. The adapter stores original bytes and a manifest outside the selected workspace in `%LOCALAPPDATA%\GHOSTZERO\recovery`, applies a user-only ACL, enforces 100 MiB/seven-day retention, stages replacements relative to validated directory handles, flushes staged data, performs handle-relative rename, and verifies installed file identity and SHA-256. A failure triggers reverse-order rollback and per-file status; incomplete rollback is reported as partial failure with retained recovery data. The standalone runtime does not support deletion, arbitrary file creation outside the selected workspace, process execution, test/build execution, dependency installation, Git, portable GHOST Skill integration, or coding-agent delegation.

Concurrency checks compare file identity and SHA-256 during preview preparation and immediately before replacement. Windows file rename does not provide an atomic compare-and-swap against a previously observed file identity; a sufficiently timed concurrent replacement in the final check-to-rename interval remains a residual limitation. The implementation therefore does not claim race-free conditional replacement against a concurrently modifying same-user process. Recovery-store setup uses local filesystem ACLs and path checks; a privileged actor or same-user process able to tamper with the local recovery hierarchy is outside the guarantee.

The Phase 4 suite uses mocked transport and temporary directories. It must verify approval/decline, new and existing targets, stale-file abort, multi-file rollback, cancellation, handle/staging cleanup, exclusions, limits, and regression compatibility. No live Groq request is needed.

### Revised product milestones
- **Phase 5 — optional verification infrastructure:** defer implementation until a concrete standalone or integration requirement exists. If built, expose a reusable, policy-gated capability only where GHOSTZERO owns the execution environment; use host-native command and verification tools in Skill integrations.
- **Phase 6.1 — initial Codex Skill:** implemented at the repository-level Codex location. The portable capability contract and same-agent sequential fallback are defined; Codex explicit invocation and sequential examples were verified. A native delegation attempt failed during agent creation, so parallel execution is not demonstrated.
- **Phase 6 — frozen:** additional host adapters and distribution work are outside this release. Other hosts remain potential future integrations and require separate approval.
- **Phase 7.1 — Skill orchestration workflow: implemented:** the Codex Skill assesses outcomes, acceptance criteria, complexity, dependencies, primary-agent ownership, delegation value, minimal roles, bounded handoffs, relevant host capabilities, execution mode, result conflicts/gaps, and host-native verification. It avoids invented numeric cost estimates and treats unknown capabilities as a reason for sequential fallback. No runtime or separate agents were added by this phase.
- **Remaining Phase 7 work — planned:** improve orchestration only where concrete host workflows justify it; cross-host budget comparison and host-specific capability integration remain open. More agents are not inherently better; coordination cost remains part of the decision.

Open architecture decisions include distribution beyond the repository-level Codex Skill, per-host capability APIs and adapters, the boundary between direct Skill guidance and optional AGENTZERO state, and how to estimate comparable token/cost budgets across hosts. Native Codex parallel delegation remains unverified in this environment; the Skill requires observable creation and collected results before claiming it.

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

Hard ceiling: eight model calls per task, not a target. No automatic retries or unnecessary agent calls. The implemented agent allows eight total tool actions and up to five files per edit transaction. Three approved process runs per task remain future work. Keep context relevant and bounded, avoid duplicate tool output, and stop safely on malformed requests, policy violations, exhausted budgets, provider failure, or cancellation. The existing troubleshooting orchestration retains its implemented four-request maximum and is documented separately.

### Skills and security

The portable Codex GHOST Skill is instruction-only at `.agents/skills/ghost/SKILL.md`; it does not execute code, load executable hooks, grant permissions, or enforce host policy. The optional standalone PowerShell runtime has no Skill-loading subsystem. Treat repository, Skill, model, and process output as untrusted. Keep BYOK secrets out of prompts, Skills, logs, files, and child-process environments. Keep task content in memory except bounded recovery snapshots.

## Data handling and preserved MVP behavior
The existing troubleshooting MVP continues to disclose that pasted content is sent to Groq, request users to remove sensitive content, and keep no prompt/response history. Its fixed read-only diagnostic allowlist and one-time `RUN` approval remain unchanged. The optional standalone runtime supports bounded inspection and approved file replacement; it has no process execution or test/build verification. The initial Codex GHOST Skill and Phase 7.1 decision workflow are implemented. Phase 6 is frozen; other host adapters are outside this release. Remaining Phase 7 work is planned and must not be described as implemented. Phase 7.2 benchmarking is incomplete, and the Phase 7.2R runner is experimental and not approved for routine execution.

