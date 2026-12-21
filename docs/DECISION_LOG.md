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
- **Status:** APPROVED product direction; prototype implementation is recorded in D-006.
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

## Record template
### D-XXX: Short title
- **Status:** PROPOSED / APPROVED / REJECTED / SUPERSEDED
- **Date:**
- **Context:**
- **Decision:**
- **Consequences and risks:**
- **Approval:**

