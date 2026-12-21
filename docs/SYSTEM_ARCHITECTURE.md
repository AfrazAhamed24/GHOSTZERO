# System Architecture

## Status

This document separates the **implemented troubleshooting MVP and Agent Orchestration Prototype** from the **approved but unimplemented coding-agent architecture**. Approval is not evidence that planned capabilities exist. The existing code remains the behavior and regression baseline.

## Implemented: troubleshooting and orchestration

The Windows PowerShell 5.1 CLI uses built-in facilities and direct HTTPS to Groq (`openai/gpt-oss-120b`). It accepts pasted error/code text, returns text-only suggestions, and offers only fixed read-only `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics after one-time explicit approval. It does not inspect project files, edit files, or run model-generated commands.

The existing Agent Zero controller concurrently dispatches Code Analyst, Runtime Expert, and Dependency Agent through an in-process runspace pool (maximum three workers), then requests Fix Engineer synthesis. The normal orchestration ceiling is four requests: three specialists and one synthesis; specialists have 600-token output caps and synthesis 1,200. This is implemented troubleshooting behavior, not the coding-agent execution design. The mock suite reports 42 passing tests; live provider behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Approved target: coding agent

```text
User
 |
GHOST (user-facing agent; Groq request)
 | structured action request
AGENTZERO (deterministic policy, state, limits, approvals)
 |
Tool Broker
 +-- Filesystem Adapter (bounded workspace reads/search)
 +-- Edit Engine (approved diffs, verified recovery)
 +-- Verification Engine (approved processes)
 |
Tool result (untrusted) -> GHOST -> final response
```

Skills are local, reviewed, instruction-only context selected by the user. Specialist Agents for independent engineering work are deferred until the single-agent workflow works. AGENTZERO makes no model request of its own. Preserve the existing troubleshooting flow and specialists as a separate implemented capability.

### Workspace and filesystem

The user selects the root for each task. Canonicalize root and candidate paths using Windows path semantics; accept only relative paths contained within the canonical root. Reject traversal and reparse points, including symlinks and junctions, at each component. Revalidate containment and reparse-point status immediately before opening or modifying a file; fail closed if safe validation cannot be established.

Initial approved bounds: 200 entries per directory listing; listing depth 3; 1 MiB per file; 16 KiB extracted text per file; 20 files and 48,000 context characters per request. Cap estimates at 12,000 input tokens and 2,000 output tokens per request. Token estimates based on text length are approximate; stop and narrow context if a limit is reached. Exclude VCS metadata, generated/dependency directories, binaries, and common credential-file names by default. Never send credentials/private keys to Groq.

### Broker and permissions

Bounded listing, search, and eligible in-root text reads are automatic only after workspace authorization and disclosure that selected content is sent to Groq. Patches and processes are proposals requiring separate, explicit, per-action approval. Show the complete diff or exact executable, argument list, working directory, and known effects.

Process invocation uses structured executable-plus-arguments data through the process API with **no shell intermediary**. Never evaluate generated command text, use `Invoke-Expression`, or launch hidden/background actions. Never execute an unapproved request, privilege elevation, arbitrary downloads/network actions, or dependency/system changes without separate user authorization. Skills cannot grant permissions.

### Edit transaction and recovery

Generate a unified diff and capture target hashes before approval. Re-read and compare immediately before applying; abort on concurrent modification. Stage all files and recovery copies before changes; use atomic per-file replacement where possible and verify resulting content. On a failure, attempt rollback and verify each restored hash. Report actual per-file states, including partial application or failed recovery; never claim full rollback unless verified. Keep recovery snapshots outside the repository with an initial 100 MiB/seven-day limit. Cancellation before commit discards staging; cancellation during commit must complete rollback or report a recoverable partial state.

### Agent loop and ceilings

`User Request → GHOST → structured Tool Request → AGENTZERO validation/state transition → Tool Broker → Tool Result → GHOST → Final Response`

Eight model calls is a **hard task ceiling, not a target**. No automatic retries or unnecessary agent calls. Initial task limits: eight read/search actions, five files per edit transaction, and three approved process runs. Keep context relevant, avoid duplicating tool output, and stop on malformed requests, policy violations, exhausted budgets, provider failure, or cancellation. Return process output as untrusted data and make no unsupported verification claims.

### Skills

Local `skill.json` plus `instructions.md`, using built-in PowerShell/.NET parsing. Load only user-selected, reviewed instructions; limit each to 16 KiB. No executable hooks, scripts, or permission declarations. Skill content is untrusted and cannot alter broker policy.

## Security and provider boundaries

Keep the Groq/BYOK boundary. Never put credentials in prompts, skills, logs, files, or child-process environments. Treat repository, skill, model, and terminal output as untrusted, including for prompt-injection handling. Store task context in memory only except bounded recovery snapshots. Continue the existing disclosure before Groq requests and preserve the troubleshooting diagnostics unchanged.

No database, Docker, infrastructure, Rust migration, new provider, or dependency is approved by this architecture. The 3 GB total storage ceiling remains in force.
