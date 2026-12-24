# Decision Log

## User-approved product direction
- Positioning: “The Control Plane for Autonomous Development.”
- Long-term vision includes terminal assistance, debugging, specialised agents/orchestration, controlled execution, approvals, audit history, Git-aware workflows, CLI and desktop apps, and BYOK.

## MVP decisions
### D-001: Lightweight CLI MVP boundary
- **Status:** APPROVED
- **Decision:** Windows PowerShell 5.1 CLI using Groq first, BYOK, pasted error analysis, text-only code suggestions, and explicit approval for fixed read-only diagnostics.
- **Excluded:** Desktop, database, Docker, local LLM, multi-agent, file editing, automatic capture, and extra MVP providers.
- **Constraint:** 3 GB project storage ceiling.
- **Approval:** User implementation request.

### D-002: Groq-first provider
- **Status:** APPROVED
- **Decision:** Direct HTTPS to Groq Chat Completions; no SDK. Model `openai/gpt-oss-120b`.
- **Key:** process `GROQ_API_KEY` or masked prompt; no persistence/logging.
- **Approval:** User implementation request.

### D-003: Public BYOK provider architecture
- **Status:** APPROVED as future design direction; multi-provider implementation is outside MVP.
- **Decision:** Future supported-provider configuration distinguishes endpoint, model, auth, and API format with provider-specific adapters. Keep secrets separate from non-secret settings. Do not assume format compatibility.
- **Approval:** User provider strategy request.

### D-004: Fixed read-only diagnostic approval
- **Status:** APPROVED
- **Allowlist:** `Get-Location`; `Get-ChildItem -LiteralPath . -Force`.
- **Gate:** Show exact command, purpose, and working directory; require `RUN` once. No model-provided command execution.
- **Approval:** User implementation request.

## Earlier candidates
Python, Rust, Tokio, Clap, Tauri 2, React, TypeScript, Tailwind CSS, SQLite, and OpenAI as provider were earlier proposals, not MVP decisions.

### D-005: Terminal-first multi-agent troubleshooting direction
- **Status:** HISTORICAL product direction; troubleshooting orchestration prototype is implemented in D-006 and remains preserved.
- **Date:** 2026-12-21.
- **Context:** Evolve the existing terminal troubleshooting assistant into a visible, coordinated command center while preserving the lightweight PowerShell/Groq security baseline.
- **Decision:** Product direction includes Agent Zero orchestration, Code Analyst, Runtime Expert, Dependency Agent, Fix Engineer, visible truthful states, and a unified troubleshooting report.
- **Consequences and risks:** This entry approves the product direction; implementation details and verification are tracked separately in D-006. Preserve PowerShell 5.1, Groq/model, BYOK, no file changes, no automatic commands, and fixed approval-based diagnostics. Live API behavior, latency, and model quality remain unverified.
- **Approval:** User-approved direction in the multi-agent command-center request.

### D-006: In-process concurrent specialist wave
- **Status:** APPROVED; implemented and mock-tested as an orchestration prototype.
- **Date:** 2026-12-21.
- **Context:** Code Analyst, Runtime Expert, and Dependency Agent can inspect the same supplied problem independently.
- **Decision:** Local Agent Zero dispatches Code Analyst, Runtime Expert, and Dependency Agent concurrently via a built-in PowerShell runspace pool capped at three, then invokes Fix Engineer once. Agent Zero makes no model call. Specialist and synthesis completion ceilings are 600 and 1,200 tokens respectively; there are at most four request attempts per task.
- **Consequences and risks:** Parent-owned state collection avoids shared mutable task state. TLS 1.2 is configured once around the specialist wave and restored after cleanup. One or two specialist failures permit synthesis with explicit missing-agent states; zero successes skip synthesis. Timeout/cancellation stop pending pipelines best-effort. Provider behavior, real latency, model access, and output quality remain unverified without a live request.
- **Verification:** Full mock suite: 42 passed, 0 failed. A barrier test verified the three specialist transports overlap. Failure, timeout, cancellation, cleanup, and request/token ceilings are covered. No live Groq request was made because no API key was available.
- **Approval:** User's implementation request authorized this prototype.

### D-007: Terminal coding-agent architecture
- **Status:** APPROVED architecture; Phase 2.1 filesystem foundation, Phase 3 agent loop, and Phase 4 editing implemented; later components not started.
- **Date:** 2026-12-21.
- **Context:** The existing troubleshooting assistant and orchestration prototype are not a coding agent. The product direction is a terminal-first coding environment while preserving those existing capabilities.
- **Decision:** Approve GHOST as the user-facing coding agent, deterministic AGENTZERO policy/task controller, bounded Filesystem Adapter, Tool Broker, diff-based Edit Engine, approved Verification Engine, local reviewed instruction-only Skills, and later specialist coding agents after the single-agent workflow works.
- **Security requirements:** Explicit workspace selection; Windows path canonicalization, rejection of traversal/reparse points and multiply hard-linked files, and access-time revalidation. Multi-file edits require staged/verified recovery and truthful partial-failure reporting. Process execution uses structured executable-plus-arguments with no shell intermediary. Eight model calls is a hard task ceiling, not a target; no automatic retries or unnecessary agent calls.
- **Initial limits:** 200 directory entries/listing, depth 3, 1 MiB/file, 16 KiB extracted text/file, 20 files and 48,000 context characters/request, 12,000 estimated input tokens and 2,000 output tokens/request; eight read/search actions, five files/edit transaction, three process runs/task; recovery 100 MiB/seven days. Token estimation is approximate.
- **Consequences and risks:** Preserve current troubleshooting MVP and four-request orchestration prototype. Phase 2.1's local filesystem foundation, Phase 3 GHOST loop, and Phase 4 controlled editing are implemented; process execution, verification, skills, and coding-specialist agents remain planned. D-011 records edit behavior and its concurrency limits. Keep PowerShell 5.1 and Groq; no database, Docker, infrastructure, Rust migration, or new dependency is approved. Continue to enforce the 3 GB total storage ceiling.
- **Approval:** User-approved Phase 1 architecture and security adjustments, 2026-12-21.

### D-010: Read-only GHOST model/tool execution loop
- **Status:** APPROVED and implemented as Phase 3; read-only capabilities only.
- **Context:** The filesystem adapter alone did not provide a genuine project-aware agent, while a model must not control filesystem or execution permissions directly.
- **Decision:** Preserve the existing Groq transport and troubleshooting wrapper; add structured tool calls for only `list_files`, `read_file`, and `search_files`. AGENTZERO validates state transitions, exact schemas, relative paths, and budgets before dispatching through the Phase 2.1 adapter. The CLI requires disclosure and exact `SEND` approval before submitting task/tool content.
- **Limits and security:** Maximum eight model requests, eight filesystem actions, 12,000-token approximate input context (48,000 serialized characters), and 1,800 output tokens/request. No automatic retries. Tool output is untrusted. No edit, process, build/test, dependency, Git, skill, or specialist coding-agent capability.
- **Consequences and risks:** The default CLI entry starts GHOST; `-Mode Troubleshoot` retains the earlier troubleshooting MVP. This phase does not verify live Groq support, model behavior, or interactive Ctrl+C delivery. The existing pinned-handle adapter remains the sole filesystem boundary.
- **Verification:** Agent suite: 28 passed, 0 failed; filesystem suite: 44 passed, 0 failed, 0 skipped; troubleshooting/orchestration suite: 42 passed, 0 failed. All ran in both 32-bit and 64-bit Windows PowerShell 5.1. No live Groq request or dependency installation.
- **Approval:** User's Phase 3 implementation request.

### D-011: Controlled code editing
- **Status:** APPROVED and implemented as Phase 4.
- **Context:** The Phase 3 agent could inspect a project but could not perform user-requested code changes. Editing must reuse the pinned-handle adapter and deterministic AGENTZERO controller rather than adding path-based writes or process execution.
- **Decision:** Add only the `propose_edit` tool. It accepts one to five eligible existing/new text-file replacements with exact schemas, displays the complete diff locally, and requires exact per-transaction `APPLY` approval. Stage and replace through verified parent handles, preserve supported encodings, retain user-ACL-protected recovery copies outside the workspace (100 MiB/seven days), verify applied identity/hash, and attempt reverse rollback with truthful per-file states. Cancellation during commit triggers rollback before any subsequent model call. No delete, shell, process, build/test, dependency, Git, skill, or specialist-agent tool is added.
- **Consequences and risks:** Workspace containment continues to rely on Phase 2.1 handles and no path-based workspace fallback. File identity/hash is checked immediately before rename, but Windows does not provide an atomic compare-and-swap against the observed target identity; a narrow concurrent same-user check-to-rename race remains. Local recovery path checks/ACLs do not defend against privileged or same-user tampering. Pattern-based secret detection is incomplete. Keep the eight-model-call/eight-total-tool-action limits and no-new-dependency constraint.
- **Verification:** Mocked temporary-directory tests cover diff approval/decline, new/existing files, stale changes, multi-file rollback, cancellation, sensitive/excluded paths, hard-link rejection, and handle/staging cleanup. Final counts and architecture bitness results are recorded in `CURRENT_STATUS.md`; no live API request is part of verification.
- **Approval:** User's Phase 4 controlled code editing implementation request.

### D-008: Bounded local filesystem adapter
- **Status:** APPROVED and implemented as the initial Phase 2 adapter; its path-based traversal is superseded by D-009.
- **Date:** 2026-12-21.
- **Context:** The approved coding-agent architecture requires project inspection while preserving the existing troubleshooting MVP and security boundaries.
- **Decision:** Add a PowerShell 5.1 local-only adapter for explicit workspace selection, bounded directory listing, eligible text reads, and literal search. Integrate by loading the adapter from the existing script without changing the Groq request path. The original path-based traversal was replaced by the handle-based design in D-009.
- **Security and limits:** One fixed active workspace; Windows path containment; reject traversal, device paths, symlinks/junctions/reparse points, and files with multiple hard links. Exclude VCS/build/dependency and common sensitive paths; reject binary/unsupported encodings and credential-pattern content. Enforce 200 entries, depth 3, 1 MiB/file, 16 KiB direct-read text, eight read/search actions, 20 distinct content files, 48,000 output-context characters (approximately 12,000 tokens), and 100 search results. D-009 records the current handle-based containment guarantees.
- **Consequences and risks:** Adapter is local and read-only; it does not call Groq, feed a model, edit files, or run processes. Pattern-based credential detection can have false positives and cannot guarantee detection of every secret. Further model/tool integration requires later approval.
- **Verification:** Initial adapter verification on Windows PowerShell 5.1.26100.4652: filesystem suite 30 passed, 0 failed, 0 skipped; existing regression suite 42 passed, 0 failed. Current handle-based verification is recorded under D-009. No live API call or new dependency.
- **Approval:** User's Phase 2 implementation request, 2026-12-21.

### D-009: Handle-based workspace identity
- **Status:** APPROVED and implemented as Phase 2.1; local read-only access only.
- **Date:** 2026-12-21.
- **Context:** Path validation followed by path-based enumeration could resolve a replaced directory after validation, allowing workspace identity to change during a task.
- **Decision:** Support only fixed local NTFS volumes in Windows PowerShell 5.1. Open the volume root with `CreateFileW`, open path components with `NtOpenFile` relative to verified parent handles, retain the selected workspace root as a `SafeFileHandle`, and enumerate directories with `GetFileInformationByHandleEx`. Compare opened child file IDs with enumerated IDs. Use reparse-point open controls, reject reparse points and files with multiple hard links, fail closed on unsupported volumes/native errors, and do not provide path-based fallback traversal.
- **Consequences and limitations:** Root identity remains pinned for the task, and pathname replacement cannot redirect enumeration or reads. This is not a filesystem snapshot; concurrent in-place writes are checked by size/last-write metadata but do not have a guaranteed point-in-time view. Privileged filesystem filters/drivers and metadata manipulation are outside the guarantee. No external dependency or Groq/model integration is added.
- **Verification:** Windows PowerShell 5.1.26100.4652, both 64-bit and 32-bit: filesystem suite 42 passed, 0 failed, 0 skipped; existing regression suite 42 passed, 0 failed. Deterministic tests cover root/directory/file replacement, junction/symlink substitution, search replacement, post-open file rename, hard links, handle cleanup, repeated and multi-buffer enumeration, and the exact entry boundary. No Groq/API calls were made.
- **Approval:** User's Phase 2.1 Handle-Based Workspace Security implementation request, 2026-12-21.

## Record template
### D-XXX: Short title
- **Status:** PROPOSED / APPROVED / REJECTED / SUPERSEDED
- **Date:**
- **Context:**
- **Decision:**
- **Consequences and risks:**
- **Approval:**

