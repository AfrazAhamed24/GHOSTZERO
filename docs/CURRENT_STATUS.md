# Current Status

Updated: 2026-12-21.

## Stage summary

- **Implemented:** Windows PowerShell 5.1 troubleshooting MVP, Agent Orchestration Prototype, and local read-only Phase 2 filesystem adapter.
- **Approved:** Phase 1 coding-agent architecture and its security adjustments.
- **Planned:** GHOST model/tool loop, Tool Broker policy integration, editing, verification, and skills. Phase 2.1 is complete; later Phase 2 milestones have not started.
- **Unverified:** live Groq behavior and interactive Ctrl+C delivery/cleanup.

## Implemented functionality

The current CLI uses the direct Groq Chat Completions API with `openai/gpt-oss-120b`, BYOK, and built-in PowerShell/.NET facilities. It accepts pasted errors and optional code, returns text-only troubleshooting suggestions, and offers only fixed read-only `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics behind explicit one-time approval. It does not read project files, edit files, or run generated/arbitrary commands.

The implemented Agent Zero orchestration runs Code Analyst, Runtime Expert, and Dependency Agent concurrently in an in-process runspace pool capped at three, followed by Fix Engineer synthesis. It makes at most four requests in a normal task; specialist/synthesis completion limits are 600/1,200 tokens. Partial failures are represented explicitly. This remains a troubleshooting prototype and is distinct from the approved coding-agent design.

The local filesystem adapter is loaded by `ghostzero.ps1` and provides explicit workspace contexts plus bounded listing, read, and literal-search functions. Phase 2.1 replaces path-based traversal with a pinned workspace directory handle on fixed local NTFS volumes. Built-in `Add-Type`/P/Invoke opens child paths relative to verified parent handles, enumerates by directory handle, validates volume/file IDs, rejects reparse points and multiply hard-linked files, and disposes native handles. There is no path-based fallback. The adapter is not connected to Groq, the troubleshooting request path, or a GHOST tool loop. It enforces exclusions, 200 entries, depth 3, 1 MiB files, 16 KiB direct-read text, eight read/search actions, 20 content files, 48,000 serialized output characters, and 12,000 approximate input tokens.

## Verification and unverified behavior

- The documented Windows PowerShell 5.1 mock suite reports **42 passed, 0 failed**. Tests cover overlap, state transitions, partial failures, timeouts, cooperative cancellation, TLS restoration, credential suppression, API error handling, and diagnostic approval.
- The local filesystem suite reports **42 passed, 0 failed, 0 skipped** in both 64-bit and 32-bit Windows PowerShell 5.1.26100.4652. It includes deterministic root/directory/file replacement, junction/symlink substitution, search replacement, file rename after open, hard-link rejection, handle cleanup, repeated and multi-buffer enumeration, exact entry boundaries, exclusions, and all approved resource limits.
- The existing troubleshooting/orchestration regression suite reports **42 passed, 0 failed** in both 64-bit and 32-bit Windows PowerShell 5.1.26100.4652. No live Groq request was made; `GROQ_API_KEY` was unset.
- No live Groq request was made for the orchestration verification; account access, live latency, provider concurrency, and response quality remain unverified.
- Interactive Ctrl+C delivery and cleanup remain unverified: the available pseudo-terminal did not deliver a console interrupt. Cooperative cancellation-token tests do not establish interactive cancellation.
- The Phase 2.1 implementation and tests used local fixtures only. No Groq/API calls, Git operations, dependency installation, file editing capability, or process-execution capability were added.

## Remaining approved architecture — planned, not implemented

GHOST is the future user-facing coding agent. Deterministic AGENTZERO will validate tool requests and manage task state, budgets, permissions, approval, and cancellation. The Phase 2 Filesystem Adapter is implemented; the Tool Broker/model loop, diff-based Edit Engine, Verification Engine, and local reviewed instruction-only Skills remain planned. Specialist coding agents are deferred until the single-agent workflow works.

The handle-based adapter supports fixed local NTFS only and fails closed on unsupported volumes or native/identity errors. It prevents path replacement from redirecting traversal, but is not an NTFS snapshot: concurrent in-place writes are checked by size/last-write metadata and cannot be guaranteed as a coherent point-in-time view against privileged actors, filesystem filters/drivers, or metadata manipulation. Approved future constraints include verified recovery and truthful partial-failure reporting for multi-file edits; structured executable-plus-arguments process execution without a shell intermediary; and a hard ceiling of eight model calls per task, not a target. Automatic retries and unnecessary model/agent calls are prohibited. The detailed limits and acceptance requirements are recorded in `PRODUCT_REQUIREMENTS.md`, `SYSTEM_ARCHITECTURE.md`, and `SECURITY_POLICY.md`.

Preserve the current troubleshooting MVP and orchestration prototype, Groq/BYOK, PowerShell 5.1, and the 3 GB total storage ceiling. No database, Docker, infrastructure, Rust migration, or new dependencies are approved. Phase 2 stops at the local filesystem adapter; do not begin Phase 3 without explicit approval.

## Status/document alignment

`DEVELOPMENT_ROADMAP.md` records Phase 2.1 as complete and the later milestones as not started. `DECISION_LOG.md` records the coding-agent architecture separately from the historical troubleshooting decision and implemented filesystem prototype.
