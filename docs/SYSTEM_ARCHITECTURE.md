# System Architecture

## Status

This document distinguishes the **implemented read-only GHOST agent loop**, **troubleshooting MVP**, **Agent Orchestration Prototype**, and **Phase 2.1 filesystem adapter** from later approved coding-agent capabilities. Editing, process execution, verification, skills, and specialist coding agents are not implemented.

## Implemented: troubleshooting and orchestration

The Windows PowerShell 5.1 troubleshooting CLI uses built-in facilities and direct HTTPS to Groq (`openai/gpt-oss-120b`). Its interactive troubleshooting flow accepts pasted error/code text, returns text-only suggestions, and offers only fixed read-only `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics after one-time explicit approval. It does not send project files to Groq, edit files, or run model-generated commands.

The existing Agent Zero controller concurrently dispatches Code Analyst, Runtime Expert, and Dependency Agent through an in-process runspace pool (maximum three workers), then requests Fix Engineer synthesis. The normal orchestration ceiling is four requests: three specialists and one synthesis; specialists have 600-token output caps and synthesis 1,200. This is implemented troubleshooting behavior, not the coding-agent execution design. The mock suite reports 42 passing tests; live provider behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Implemented: local Phase 2 filesystem adapter

`ghostzero.filesystem.ps1` is loaded by the main script and provides local functions `New-GhostWorkspaceContext`/`Select-GhostWorkspace`, `Get-GhostWorkspaceListing`, `Read-GhostWorkspaceFile`, and `Search-GhostWorkspaceText`. A task selects one fixed canonical workspace root; subsequent actions accept only relative paths and consume a shared eight-action budget. The adapter is supported only on fixed local NTFS volumes and remains model-agnostic; the Phase 3 GHOST loop invokes its existing functions.

Listing/search are bounded to 200 entries per operation and directory depth 3. File reads are limited to 1 MiB and 16 KiB extracted text; supported encodings are strict UTF-8 and BOM-marked UTF-16. Search returns literal-match snippets with relative paths and line numbers, at most 100 results. Workspace outputs are additionally limited to 20 distinct content files and 48,000 serialized context characters (approximately 12,000 input tokens).

VCS, dependency/build output, common credential directories/files, private-key files, binary/unsupported encodings, and content matching credential patterns are excluded or rejected. The adapter uses built-in `Add-Type`/P/Invoke: `CreateFileW` opens the local volume root, `NtOpenFile` opens each child relative to its verified parent handle with reparse-point controls, `GetFileInformationByHandleEx` enumerates directories, and handle metadata verifies volume serials, file IDs, attributes, link counts, sizes, and timestamps. The selected workspace root stays pinned by a `SafeFileHandle` for the task; enumerated child IDs are checked before use, and no path-based fallback traversal is used. Root, child, and queued enumeration handles are explicitly disposed. These are local adapter protections, not permission enforcement for model actions; the future Tool Broker remains unimplemented.

The handle design prevents pathname replacement from redirecting traversal and fails closed on identity mismatches or native errors. It is not a filesystem snapshot: concurrent in-place writes are checked using size/last-write metadata but cannot be guaranteed to produce a coherent point-in-time view against privileged actors, filesystem filters/drivers, or metadata manipulation. The native implementation has been exercised in 32-bit and 64-bit Windows PowerShell 5.1.

## Implemented: Phase 3 GHOST read-only agent loop

The default `ghostzero.ps1` mode selects a workspace and runs GHOST; `-Mode Troubleshoot` retains the historical troubleshooting flow. Before a model request, the CLI discloses that the task and selected tool results will be sent to Groq and requires exact `SEND` approval. GHOST uses the existing Groq endpoint/model and BYOK transport with structured function tools. The troubleshooting `Invoke-GroqAnalysis` compatibility wrapper and existing orchestration remain intact.

AGENTZERO is the deterministic controller in the same PowerShell process. It enforces a finite state-transition graph, validates tool-call IDs, tool names, exact argument sets/types, relative paths, sensitive-content checks, model/action budgets, and context limits. The only tools are `list_files`, `read_file`, and `search_files`; all route through the Phase 2.1 adapter. No path-based fallback exists. Tool outputs are marked untrusted and returned to Groq in the following model turn. Invalid requests, cancellation, API/adapter failures, empty/malformed responses, and exhausted budgets stop safely; there are no automatic retries.

Limits per task: at most eight model requests, eight filesystem actions, an input context ceiling of 48,000 serialized characters (approximately 12,000 tokens), and 1,800 output tokens per request. The adapter's own file, directory, exclusion, and workspace-context limits remain in force. Tool dispatch does not include editing, process execution, build/test execution, dependency installation, Git, or skills. The mocked loop suite covers state, validation, budgets, cancellation, injection, credential suppression, adapter errors, and cleanup; live Groq behavior remains unverified.

## Remaining approved architecture

```text
User
 |
GHOST (user-facing agent; Groq request)
 | structured action request
AGENTZERO (implemented read-only policy, state, limits, cancellation)
 |
Read-only Tool Broker
 +-- Filesystem Adapter (implemented bounded workspace reads/search)
 |
Tool result (untrusted) -> GHOST -> final response
```

The read-only broker and single-agent loop are implemented. The Edit Engine (approved diffs and verified recovery), Verification Engine (approved processes), and reviewed instruction-only Skills remain planned. Specialist Agents for independent engineering work are deferred until the single-agent workflow is proven. AGENTZERO makes no model request of its own. Preserve the existing troubleshooting flow and specialists as a separate implemented capability.

### Workspace and filesystem

The user selects the root for each task. In the implemented adapter, only fixed local NTFS volumes are supported. Open and retain a directory handle for the selected root, record its volume serial/file ID, and traverse one component at a time using `NtOpenFile` relative to the verified parent handle. Enumerate with `GetFileInformationByHandleEx`; compare each opened child ID with the enumerated ID. Use reparse-point open controls and reject reparse points, traversal, and files with multiple hard links. Do not use path-based fallback traversal. Fail closed if qualification, opening, identity checks, or native operations fail. This pins traversal identity but does not provide a snapshot against in-place writes or privileged filesystem interference.

Approved bounds are implemented for the filesystem adapter: 200 entries per listing/search scope; listing/search depth 3; 1 MiB per file; 16 KiB extracted text per direct file read; 20 distinct content files and 48,000 serialized workspace-output characters per task; estimated input tokens are calculated as characters divided by four. Token estimates are approximate. The approved 2,000 output-token ceiling applies to a future GHOST request and is not enforced by this filesystem-only phase.

### Future broker expansion and permissions

Bounded listing, search, and eligible in-root text reads are automatic only after workspace authorization and disclosure that selected content is sent to Groq. Patches and processes are proposals requiring separate, explicit, per-action approval. Show the complete diff or exact executable, argument list, working directory, and known effects.

Process invocation uses structured executable-plus-arguments data through the process API with **no shell intermediary**. Never evaluate generated command text, use `Invoke-Expression`, or launch hidden/background actions. Never execute an unapproved request, privilege elevation, arbitrary downloads/network actions, or dependency/system changes without separate user authorization. Skills cannot grant permissions.

### Edit transaction and recovery

Generate a unified diff and capture target hashes before approval. Re-read and compare immediately before applying; abort on concurrent modification. Stage all files and recovery copies before changes; use atomic per-file replacement where possible and verify resulting content. On a failure, attempt rollback and verify each restored hash. Report actual per-file states, including partial application or failed recovery; never claim full rollback unless verified. Keep recovery snapshots outside the repository with an initial 100 MiB/seven-day limit. Cancellation before commit discards staging; cancellation during commit must complete rollback or report a recoverable partial state.

### Agent loop and ceilings

`User Request → GHOST → Groq structured Tool Request → AGENTZERO validation/state transition → read-only Tool Broker → Phase 2.1 Filesystem Adapter → Tool Result → GHOST → Final Response`

The implemented loop enforces eight model calls and eight read/search actions as **hard task ceilings, not targets**. It uses no automatic retries. Future edit/process limits remain unimplemented. Keep context relevant, avoid duplicating tool output, and stop on malformed requests, policy violations, exhausted budgets, provider failure, or cancellation. No verification claims are made because no build/test process tool exists.

### Skills

Local `skill.json` plus `instructions.md`, using built-in PowerShell/.NET parsing. Load only user-selected, reviewed instructions; limit each to 16 KiB. No executable hooks, scripts, or permission declarations. Skill content is untrusted and cannot alter broker policy.

## Security and provider boundaries

Keep the Groq/BYOK boundary. Never put credentials in prompts, skills, logs, files, or child-process environments. Treat repository, skill, model, and terminal output as untrusted, including for prompt-injection handling. Store task context in memory only except bounded recovery snapshots. Continue the existing disclosure before Groq requests and preserve the troubleshooting diagnostics unchanged.

No database, Docker, infrastructure, Rust migration, new provider, or dependency is approved by this architecture. The 3 GB total storage ceiling remains in force. Phase 2 stops at the local adapter, which Phase 3 now uses for read-only inspection; editing, process execution, verification, skills, and specialist coding agents remain out of scope.
