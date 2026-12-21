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

## Record template
### D-XXX: Short title
- **Status:** PROPOSED / APPROVED / REJECTED / SUPERSEDED
- **Date:**
- **Context:**
- **Decision:**
- **Consequences and risks:**
- **Approval:**

