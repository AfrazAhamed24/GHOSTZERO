# System Architecture

## Status

This document separates the **implemented troubleshooting MVP and Agent Orchestration Prototype** from the **approved but unimplemented coding-agent architecture**. Approval is not evidence that planned capabilities exist. The existing code remains the behavior and regression baseline.

## Implemented: troubleshooting and orchestration

The Windows PowerShell 5.1 troubleshooting CLI uses built-in facilities and direct HTTPS to Groq (`openai/gpt-oss-120b`). Its interactive troubleshooting flow accepts pasted error/code text, returns text-only suggestions, and offers only fixed read-only `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics after one-time explicit approval. It does not send project files to Groq, edit files, or run model-generated commands.

The existing Agent Zero controller concurrently dispatches Code Analyst, Runtime Expert, and Dependency Agent through an in-process runspace pool (maximum three workers), then requests Fix Engineer synthesis. The normal orchestration ceiling is four requests: three specialists and one synthesis; specialists have 600-token output caps and synthesis 1,200. This is implemented troubleshooting behavior, not the coding-agent execution design. The mock suite reports 42 passing tests; live provider behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Implemented: local Phase 2 filesystem adapter

`ghostzero.filesystem.ps1` is loaded by the main script and provides local functions `New-GhostWorkspaceContext`/`Select-GhostWorkspace`, `Get-GhostWorkspaceListing`, `Read-GhostWorkspaceFile`, and `Search-GhostWorkspaceText`. A task selects one fixed canonical workspace root; subsequent actions accept only relative paths and consume a shared eight-action budget. The adapter is supported only on fixed local NTFS volumes and does not invoke Groq, build a prompt, or connect to a model/tool loop.

Listing/search are bounded to 200 entries per operation and directory depth 3. File reads are limited to 1 MiB and 16 KiB extracted text; supported encodings are strict UTF-8 and BOM-marked UTF-16. Search returns literal-match snippets with relative paths and line numbers, at most 100 results. Workspace outputs are additionally limited to 20 distinct content files and 48,000 serialized context characters (approximately 12,000 input tokens).

VCS, dependency/build output, common credential directories/files, private-key files, binary/unsupported encodings, and content matching credential patterns are excluded or rejected. The adapter uses built-in `Add-Type`/P/Invoke: `CreateFileW` opens the local volume root, `NtOpenFile` opens each child relative to its verified parent handle with reparse-point controls, `GetFileInformationByHandleEx` enumerates directories, and handle metadata verifies volume serials, file IDs, attributes, link counts, sizes, and timestamps. The selected workspace root stays pinned by a `SafeFileHandle` for the task; enumerated child IDs are checked before use, and no path-based fallback traversal is used. Root, child, and queued enumeration handles are explicitly disposed. These are local adapter protections, not permission enforcement for model actions; the future Tool Broker remains unimplemented.

The handle design prevents pathname replacement from redirecting traversal and fails closed on identity mismatches or native errors. It is not a filesystem snapshot: concurrent in-place writes are checked using size/last-write metadata but cannot be guaranteed to produce a coherent point-in-time view against privileged actors, filesystem filters/drivers, or metadata manipulation. The native implementation has been exercised in 32-bit and 64-bit Windows PowerShell 5.1.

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

The user selects the root for each task. In the implemented adapter, only fixed local NTFS volumes are supported. Open and retain a directory handle for the selected root, record its volume serial/file ID, and traverse one component at a time using `NtOpenFile` relative to the verified parent handle. Enumerate with `GetFileInformationByHandleEx`; compare each opened child ID with the enumerated ID. Use reparse-point open controls and reject reparse points, traversal, and files with multiple hard links. Do not use path-based fallback traversal. Fail closed if qualification, opening, identity checks, or native operations fail. This pins traversal identity but does not provide a snapshot against in-place writes or privileged filesystem interference.

Approved bounds are implemented for the filesystem adapter: 200 entries per listing/search scope; listing/search depth 3; 1 MiB per file; 16 KiB extracted text per direct file read; 20 distinct content files and 48,000 serialized workspace-output characters per task; estimated input tokens are calculated as characters divided by four. Token estimates are approximate. The approved 2,000 output-token ceiling applies to a future GHOST request and is not enforced by this filesystem-only phase.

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

No database, Docker, infrastructure, Rust migration, new provider, or dependency is approved by this architecture. The 3 GB total storage ceiling remains in force. Phase 2 stops at the local adapter; the model/tool loop, editing, process execution, verification, skills, and specialist coding agents remain out of scope.
