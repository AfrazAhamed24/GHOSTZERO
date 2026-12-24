# System Architecture

## Status

This document distinguishes the **implemented Phases 1–4 standalone reference runtime**, **Phase 6.1 Codex Skill**, and **Phase 7.1 orchestration workflow** from potential future host integrations and remaining Phase 7 work. GHOSTZERO's primary product improves the decisions and workflow of existing AI coding agents; the host remains responsible for development and uses its native tools and permissions. Phase 5 standalone verification infrastructure is deferred.

## Primary product architecture

The initial repository-level Codex Skill at `.agents/skills/ghost/SKILL.md` provides portable orchestration methodology: understand requests and project context, assess complexity/dependencies, decide whether delegation is worthwhile, decompose bounded work, select roles, schedule supported work, minimize context/cost, prevent duplication, and integrate and verify results. GitHub Copilot, Claude Code, OpenCode, and other agents are potential future integrations, not demonstrated compatible hosts.

Host-specific adapters are potential future integrations and are outside the frozen Phase 6 scope. The host agent remains responsible for inspection, code edits, commands, tests, and native sub-agent execution. If delegation is unavailable or not worthwhile, GHOST falls back to sequential host work and must not pretend to create parallel agents.

AGENTZERO evolves into a lightweight deterministic component for task/dependency state, applicable policies, context/budget tracking, coordination, and result tracking. It is not mandatory for basic Skill use that the host can handle directly. Where the optional standalone runtime owns side effects, AGENTZERO continues to enforce its local policies.

## Implemented: troubleshooting and orchestration

The Windows PowerShell 5.1 troubleshooting CLI uses built-in facilities and direct HTTPS to Groq (`openai/gpt-oss-120b`). Its interactive troubleshooting flow accepts pasted error/code text, returns text-only suggestions, and offers only fixed read-only `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics after one-time explicit approval. It does not send project files to Groq, edit files, or run model-generated commands.

The existing Agent Zero controller concurrently dispatches Code Analyst, Runtime Expert, and Dependency Agent through an in-process runspace pool (maximum three workers), then requests Fix Engineer synthesis. The normal orchestration ceiling is four requests: three specialists and one synthesis; specialists have 600-token output caps and synthesis 1,200. This is implemented troubleshooting behavior, not the coding-agent execution design. The mock suite reports 42 passing tests; live provider behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Implemented: local Phase 2 filesystem adapter

`ghostzero.filesystem.ps1` is loaded by the main script and provides local functions `New-GhostWorkspaceContext`/`Select-GhostWorkspace`, `Get-GhostWorkspaceListing`, `Read-GhostWorkspaceFile`, and `Search-GhostWorkspaceText`. A task selects one fixed canonical workspace root; subsequent actions accept only relative paths and consume a shared eight-action budget. The adapter is supported only on fixed local NTFS volumes and remains model-agnostic; the Phase 3 GHOST loop invokes its existing functions.

Listing/search are bounded to 200 entries per operation and directory depth 3. File reads are limited to 1 MiB and 16 KiB extracted text; supported encodings are strict UTF-8 and BOM-marked UTF-16. Search returns literal-match snippets with relative paths and line numbers, at most 100 results. Workspace outputs are additionally limited to 20 distinct content files and 48,000 serialized context characters (approximately 12,000 input tokens).

VCS, dependency/build output, common credential directories/files, private-key files, binary/unsupported encodings, and content matching credential patterns are excluded or rejected. The adapter uses built-in `Add-Type`/P/Invoke: `CreateFileW` opens the local volume root, `NtOpenFile` opens each child relative to its verified parent handle with reparse-point controls, `GetFileInformationByHandleEx` enumerates directories, and handle metadata verifies volume serials, file IDs, attributes, link counts, sizes, and timestamps. The selected workspace root stays pinned by a `SafeFileHandle` for the task; enumerated child IDs are checked before use, and no path-based fallback traversal is used. Root, child, and queued enumeration handles are explicitly disposed. These are local adapter protections, not permission enforcement for model actions; the future Tool Broker remains unimplemented.

The handle design prevents pathname replacement from redirecting traversal and fails closed on identity mismatches or native errors. It is not a filesystem snapshot: concurrent in-place writes are checked using size/last-write metadata but cannot be guaranteed to produce a coherent point-in-time view against privileged actors, filesystem filters/drivers, or metadata manipulation. The native implementation has been exercised in 32-bit and 64-bit Windows PowerShell 5.1.

## Implemented reference runtime: Phase 3 GHOST agent loop

The default `ghostzero.ps1` mode selects a workspace and runs GHOST; `-Mode Troubleshoot` retains the historical troubleshooting flow. Before a model request, the CLI discloses that the task and selected tool results will be sent to Groq and requires exact `SEND` approval. GHOST uses the existing Groq endpoint/model and BYOK transport with structured function tools. The troubleshooting `Invoke-GroqAnalysis` compatibility wrapper and existing orchestration remain intact.

AGENTZERO is the deterministic controller in the same PowerShell process. It enforces a finite state-transition graph, validates tool-call IDs, tool names, exact argument sets/types, relative paths, sensitive-content checks, model/action budgets, and context limits. Inspection tools `list_files`, `read_file`, and `search_files` route through the Phase 2.1 adapter. `propose_edit` routes to its handle-based edit transaction and is counted as a task action. No path-based workspace fallback exists. Tool outputs are marked untrusted and returned to Groq in the following model turn. Invalid requests, cancellation, API/adapter failures, empty/malformed responses, and exhausted budgets stop safely; there are no automatic retries.

Limits per task: at most eight model requests, eight total tool actions, an input context ceiling of 48,000 serialized characters (approximately 12,000 tokens), and 1,800 output tokens per request. The adapter's own file, directory, exclusion, and workspace-context limits remain in force. Tool dispatch does not include process execution, build/test execution, dependency installation, Git, or skills. The mocked loop suite covers state, validation, budgets, cancellation, injection, credential suppression, adapter errors, edits, and cleanup; live Groq behavior remains unverified.

## Implemented: Phase 4 controlled edit engine

The edit tool accepts one to five exact `{ path, content }` changes. Paths remain workspace-relative and must pass existing exclusion/sensitivity rules; existing targets are opened relative to validated parent handles, and only regular, non-reparse, single-link text files within the existing byte/character bounds are eligible. New text files are permitted; delete and rename requests are not.

The adapter captures original bytes, file ID, and SHA-256; prepares a complete local diff; and returns it to the interactive CLI, which requires exact `APPLY` approval per transaction. No workspace write occurs before approval. After approval, bounded recovery snapshots and a manifest are retained outside the workspace in a user-ACL-protected local store. Recovery is capped at 100 MiB with seven-day retention. All replacement bytes are staged through native relative opens, flushed, atomically renamed into place, and re-opened for identity/hash verification. A failure initiates reverse-order rollback; result states distinguish applied, rolled back, and partial/recovery-required outcomes. Workspace handles, staging handles, and temporary bytes have explicit cleanup paths.

The selected root is pinned for the task; child parents and stage/rename operations are handle-relative. Pre-commit and immediate pre-replacement checks compare file ID and content hash, preventing ordinary stale-preview writes. NTFS rename has no expected-file-ID compare-and-swap, leaving a narrow check-to-rename race against a concurrent same-user process; the implementation does not claim a race-free conditional update. Recovery uses a user-local ACL-protected path outside the selected workspace; tampering by a privileged actor or a same-user process with access to that store is outside the guarantee. Pattern-based secret detection is not complete.

Approval/cancellation and transaction errors do not enable process execution, tests/builds, dependency installation, Git, skills, or specialist agents. No external dependency or live API test is used by local edit transactions.

## Existing implementation and revised milestones

Phases 1–4 remain implemented in the PowerShell 5.1 runtime: troubleshooting, orchestration prototype, Phase 2.1 handle-based filesystem access, Phase 3 Groq tool loop, and Phase 4 approval-gated edits. Preserve this as a reference and optional standalone mode; do not expand it to duplicate established host-agent capabilities.

```text
Primary: User -> Host coding agent + GHOST Skill -> host-native tools/delegation -> result integration
                                  |
                         optional host adapter
                                  |
              AGENTZERO where deterministic state/policy is required

Optional standalone: User -> GHOST -> AGENTZERO -> Phase 2.1 adapter / Phase 4 edit engine
```

**Phase 5 — optional verification infrastructure, deferred:** Reuse the approved-process design only for standalone operation or integrations that genuinely need GHOSTZERO-owned execution. Host integrations should use native execution and verification rather than duplicating them.

**Phase 6.1 — initial Codex Skill: implemented.** The Skill and capability snapshot contract are at `.agents/skills/ghost/SKILL.md`. Codex CLI 0.169.0 explicitly discovered/invoked it; simple-task and same-agent sequential-fallback examples completed. The broader host-adapter interface is defined as a logical contract, not executable adapter code. Codex reported the `multi_agent_v2` feature enabled, but native agent creation failed with `invalid thread-store request: no rollout found`; parallel delegation was not demonstrated.

**Phase 6 is frozen.** Additional host adapters and distribution work are outside this release and require separate approval. GitHub Copilot, Claude Code, OpenCode, and other hosts remain potential integrations only.

**Phase 7.1 — Skill orchestration workflow: implemented.** The existing Codex Skill defines the decision flow from outcome/acceptance criteria through complexity and dependency assessment, primary-agent ownership, delegation value, minimal role selection, bounded handoffs, capability-gated execution choice, result reconciliation, and host-native verification. It limits capability checks to relevant evidence, minimizes handoff context, avoids numeric cost claims without host data, and uses honest sequential fallback when evidence is unknown. This is portable Skill guidance; it adds no mandatory runtime and does not change Phase 6's capability contract.

**Phase 7.2 — comparative benchmark: incomplete.** No valid completed A/B results are available; no quality, efficiency, or token-savings claims are supported.

**Phase 7.2R — recovery runner: experimental and unsafe for routine execution.** The helper does not own or reliably cancel the Codex process. Its source also failed PowerShell 7.7.1 parsing at line 167 during the integration investigation. Live Codex JSONL event types were observed, but the harmless command event failed with access denied in the isolated temporary workspace. Do not run this runner as a benchmark tool.

Remaining Phase 7 work is planned and must be justified by concrete host workflows. Open decisions include distribution beyond the repository-level Codex Skill, concrete host capability APIs, state ownership/persistence, and cross-host budget estimation. Native parallel execution remains unverified unless actual host creation and collected results are observable.

### Workspace and filesystem

The user selects the root for each task. In the implemented adapter, only fixed local NTFS volumes are supported. Open and retain a directory handle for the selected root, record its volume serial/file ID, and traverse one component at a time using `NtOpenFile` relative to the verified parent handle. Enumerate with `GetFileInformationByHandleEx`; compare each opened child ID with the enumerated ID. Use reparse-point open controls and reject reparse points, traversal, and files with multiple hard links. Do not use path-based fallback traversal. Fail closed if qualification, opening, identity checks, or native operations fail. This pins traversal identity but does not provide a snapshot against in-place writes or privileged filesystem interference.

Filesystem bounds remain implemented: 200 entries per listing/search scope; listing/search depth 3; 1 MiB per file; 16 KiB extracted text per direct file read; 20 distinct content files and 48,000 serialized workspace-output characters per task. The GHOST loop applies an approximate input ceiling of 12,000 tokens and 1,800 output tokens per request. Token estimates are approximate; these model limits are separate from filesystem-adapter limits.

### Optional standalone verification boundary (Phase 5 deferred)

The host Skill does not replace host-native execution or approval. In standalone operation, the existing bounded inspection and Phase 4 edit permissions remain unchanged. Any future GHOSTZERO-owned process execution must use the previously approved structured executable-plus-arguments design and per-invocation approval, and must be justified by a concrete standalone/integration requirement.

Where GHOSTZERO owns process execution, use structured executable-plus-arguments data through the process API with **no shell intermediary**. Never evaluate generated command strings, use `Invoke-Expression`, or launch hidden/background actions. Never allow privilege elevation, arbitrary downloads/network actions, dependency installation, or system configuration changes. A Skill cannot grant permissions or bypass host policy.

### Edit transaction and recovery

Generate a unified diff and capture target hashes before approval. Re-read and compare immediately before applying; abort on concurrent modification. Stage all files and recovery copies before changes; use atomic per-file replacement where possible and verify resulting content. On a failure, attempt rollback and verify each restored hash. Report actual per-file states, including partial application or failed recovery; never claim full rollback unless verified. Keep recovery snapshots outside the repository with an initial 100 MiB/seven-day limit. Cancellation before commit discards staging; cancellation during commit must complete rollback or report a recoverable partial state.

### Existing standalone agent loop and ceilings

`User Request → GHOST → Groq structured Tool Request → AGENTZERO validation/state transition → Tool Broker → Phase 2.1 Filesystem Adapter / Phase 4 Edit Engine → Tool Result → GHOST → Final Response`

The existing standalone loop enforces eight model calls and eight total tool actions as **hard task ceilings, not targets**. It uses no automatic retries. These are not requirements for every host Skill workflow; integrations must respect host budgets and avoid redundant model calls. The optional standalone process limit remains unimplemented. Preserve honest cancellation/error handling and never claim verification that did not occur.

### Implemented initial GHOST Skill: Codex

The initial Skill is portable, reviewed orchestration guidance with a host capability snapshot contract and no executable scripts. It does not execute code or grant permissions; it instructs the host agent to use native capabilities and approvals. Additional host adapters and distribution remain open. Treat Skill and repository content as untrusted; GHOST guidance cannot override host policy.

## Security and provider boundaries

Keep the Groq/BYOK boundary. Never put credentials in prompts, skills, logs, files, or child-process environments. Treat repository, skill, model, and terminal output as untrusted, including for prompt-injection handling. Store task context in memory only except bounded recovery snapshots. Continue the existing disclosure before Groq requests and preserve the troubleshooting diagnostics unchanged.

No database, Docker, infrastructure, Rust migration, new provider, or dependency is approved by this architecture. The 3 GB GHOSTZERO project/dependency footprint ceiling remains in force. Phase 2.1 inspection and Phase 4 editing remain implemented in the optional standalone runtime. Phase 5 standalone verification is deferred. The initial Codex GHOST Skill, Phase 6.1 contract, and Phase 7.1 workflow are implemented; broader Phase 6 host integration and remaining Phase 7 work are not implemented.
