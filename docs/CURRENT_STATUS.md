# Current Status

Updated: 2026-12-21.

## Stage summary

- **Implemented:** Windows PowerShell 5.1 GHOST read-only model/tool loop (Phase 3), troubleshooting MVP, Agent Orchestration Prototype, and local read-only Phase 2.1 filesystem adapter.
- **Approved:** Phase 1 coding-agent architecture and its security adjustments.
- **Planned:** File editing, approved process execution/verification, skills, and coding-specialist agents.
- **Unverified:** live Groq tool-calling behavior, provider/model access, and interactive Ctrl+C delivery/cleanup.

## Implemented functionality

The current CLI uses the direct Groq Chat Completions API with `openai/gpt-oss-120b`, BYOK, and built-in PowerShell/.NET facilities. It accepts pasted errors and optional code, returns text-only troubleshooting suggestions, and offers only fixed read-only `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics behind explicit one-time approval. It does not read project files, edit files, or run generated/arbitrary commands.

The implemented Agent Zero orchestration runs Code Analyst, Runtime Expert, and Dependency Agent concurrently in an in-process runspace pool capped at three, followed by Fix Engineer synthesis. It makes at most four requests in a normal task; specialist/synthesis completion limits are 600/1,200 tokens. Partial failures are represented explicitly. This remains a troubleshooting prototype and is distinct from the approved coding-agent design.

The local filesystem adapter is loaded by `ghostzero.ps1` and provides explicit workspace contexts plus bounded listing, read, and literal-search functions. Phase 2.1 replaces path-based traversal with a pinned workspace directory handle on fixed local NTFS volumes. Built-in `Add-Type`/P/Invoke opens child paths relative to verified parent handles, enumerates by directory handle, validates volume/file IDs, rejects reparse points and multiply hard-linked files, and disposes native handles. There is no path-based fallback. The Phase 3 GHOST loop invokes only this adapter; the legacy troubleshooting request path remains separate. It enforces exclusions, 200 entries, depth 3, 1 MiB files, 16 KiB direct-read text, eight read/search actions, 20 content files, 48,000 serialized output characters, and 12,000 approximate input tokens.

The default CLI mode is now the GHOST project agent; `-Mode Troubleshoot` preserves the troubleshooting MVP. GHOST uses the existing Groq Chat Completions transport with structured tool definitions. AGENTZERO validates tool names, exact argument schemas, relative paths, state transitions, and budgets before dispatching only `list_files`, `read_file`, or `search_files` through the Phase 2.1 adapter. Tool results are labeled untrusted and returned to the model for further investigation. A task allows at most eight model requests and eight filesystem actions, caps output at 1,800 tokens, and enforces a serialized-context ceiling equivalent to the approved 12,000-token estimate. No automatic retries occur. A workspace and task disclosure are shown before explicit `SEND` approval.

The Phase 3 mocked suite reports 28 passed, 0 failed on both 64-bit and 32-bit Windows PowerShell 5.1. It exercises tool handoff, budgets, malformed/unauthorized requests, prompt injection, cancellation/timeouts, credential suppression, adapter errors, and handle cleanup. No live Groq request was made.

## Verification and unverified behavior

- The new GHOST agent suite reports **28 passed, 0 failed** in both 64-bit and 32-bit Windows PowerShell 5.1. It validates loop continuation, budgets, malformed/unauthorized calls, prompt injection, cancellation/timeouts, sensitive content, adapter failures, and handle cleanup.
- The local filesystem suite reports **44 passed, 0 failed, 0 skipped** in both 64-bit and 32-bit Windows PowerShell 5.1. It includes deterministic root/directory/file replacement, junction/symlink substitution, search replacement, file rename after open, hard-link rejection, handle cleanup, repeated and multi-buffer enumeration, exact entry boundaries, credential/connection-string filtering, exclusions, and all approved resource limits.
- The existing troubleshooting/orchestration regression suite reports **42 passed, 0 failed** in both 64-bit and 32-bit Windows PowerShell 5.1. No live Groq request was made; `GROQ_API_KEY` was cleared in each test process.
- No live Groq request was made for the orchestration verification; account access, live latency, provider concurrency, and response quality remain unverified.
- Interactive Ctrl+C delivery and cleanup remain unverified: the available pseudo-terminal did not deliver a console interrupt. Cooperative cancellation-token tests do not establish interactive cancellation.
- The Phase 2.1 implementation and tests used local fixtures only. No Groq/API calls, Git operations, dependency installation, file editing capability, or process-execution capability were added.

## Remaining approved architecture — planned, not implemented

GHOST is the user-facing coding agent. AGENTZERO now validates the initial read-only tool set and manages task state, budgets, and cancellation. The current tool broker does not support edits or process execution. The diff-based Edit Engine, Verification Engine, and local reviewed instruction-only Skills remain planned. Specialist coding agents are deferred until the single-agent workflow has further validation.

The handle-based adapter supports fixed local NTFS only and fails closed on unsupported volumes or native/identity errors. It prevents path replacement from redirecting traversal, but is not an NTFS snapshot: concurrent in-place writes are checked by size/last-write metadata and cannot be guaranteed as a coherent point-in-time view against privileged actors, filesystem filters/drivers, or metadata manipulation. Approved future constraints include verified recovery and truthful partial-failure reporting for multi-file edits; structured executable-plus-arguments process execution without a shell intermediary; and a hard ceiling of eight model calls per task, not a target. Automatic retries and unnecessary model/agent calls are prohibited. The detailed limits and acceptance requirements are recorded in `PRODUCT_REQUIREMENTS.md`, `SYSTEM_ARCHITECTURE.md`, and `SECURITY_POLICY.md`.

Preserve the current troubleshooting MVP and orchestration prototype, Groq/BYOK, PowerShell 5.1, and the 3 GB total storage ceiling. No database, Docker, infrastructure, Rust migration, or new dependencies are approved. Phase 3 remains read-only; do not implement editing, process execution, verification, skills, or coding-specialist agents without explicit approval.

## Status/document alignment

`DEVELOPMENT_ROADMAP.md` records Phase 2.1 and the Phase 3 read-only agent loop separately from later milestones. `DECISION_LOG.md` records the coding-agent architecture separately from the historical troubleshooting decision and implemented filesystem prototype.
