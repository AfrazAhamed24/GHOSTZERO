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
- **Status:** APPROVED architecture; implementation not started.
- **Date:** 2026-12-21.
- **Context:** The existing troubleshooting assistant and orchestration prototype are not a coding agent. The product direction is a terminal-first coding environment while preserving those existing capabilities.
- **Decision:** Approve GHOST as the user-facing coding agent, deterministic AGENTZERO policy/task controller, bounded Filesystem Adapter, Tool Broker, diff-based Edit Engine, approved Verification Engine, local reviewed instruction-only Skills, and later specialist coding agents after the single-agent workflow works.
- **Security requirements:** Explicit workspace selection; Windows path canonicalization, rejection of traversal/reparse points, and access-time revalidation. Multi-file edits require staged/verified recovery and truthful partial-failure reporting. Process execution uses structured executable-plus-arguments with no shell intermediary. Eight model calls is a hard task ceiling, not a target; no automatic retries or unnecessary agent calls.
- **Initial limits:** 200 directory entries/listing, depth 3, 1 MiB/file, 16 KiB extracted text/file, 20 files and 48,000 context characters/request, 12,000 estimated input tokens and 2,000 output tokens/request; eight read/search actions, five files/edit transaction, three process runs/task; recovery 100 MiB/seven days. Token estimation is approximate.
- **Consequences and risks:** Preserve current troubleshooting MVP and four-request orchestration prototype; the new architecture is planned, not implemented. Keep PowerShell 5.1 and Groq; no database, Docker, infrastructure, Rust migration, or new dependency is approved. Continue to enforce the 3 GB total storage ceiling.
- **Approval:** User-approved Phase 1 architecture and security adjustments, 2026-12-21.

## Record template
### D-XXX: Short title
- **Status:** PROPOSED / APPROVED / REJECTED / SUPERSEDED
- **Date:**
- **Context:**
- **Decision:**
- **Consequences and risks:**
- **Approval:**

