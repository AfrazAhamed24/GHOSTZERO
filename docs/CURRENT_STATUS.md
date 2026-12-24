# Current Status

Updated: 2026-12-24.

## Stage summary

- **Implemented:** Phases 1–4 in the Windows PowerShell 5.1 standalone reference runtime: troubleshooting MVP, Agent Orchestration Prototype, Phase 2.1 handle-based filesystem adapter, Phase 3 GHOST model/tool loop, and Phase 4 controlled code editing.
- **Phase 6.1 implemented:** Initial repository-level Codex GHOST Skill and capability contract; explicit invocation and sequential fallback were tested.
- **Phase 7.1 implemented:** The Codex Skill now defines the orchestration decision flow, efficient handoffs, result reconciliation, and verification honesty.
- **Phase 7.2 incomplete:** The comparative benchmark has no valid completed A/B results; no workflow-improvement claims are supported.
- **Phase 7.2R experimental / unsafe:** The recovery runner is not approved for routine execution. Native parallel delegation remains unverified.
- **Frozen:** Phase 6 beyond the initial Codex Skill; additional host adapters are outside this release.
- **Still planned:** Remaining Phase 7 work beyond 7.1.
- **Deferred:** Phase 5 process execution/verification infrastructure is optional for standalone operation or integrations with a concrete need; it has not started.
- **Unverified:** Live Groq tool-calling behavior, provider/model access, interactive Ctrl+C delivery, and the final check-to-rename concurrency window described below.

## Implemented functionality

The CLI retains its direct Groq Chat Completions integration, `openai/gpt-oss-120b`, BYOK handling, troubleshooting mode, and three-specialist orchestration prototype. Troubleshooting accepts pasted errors/code and offers only its fixed read-only diagnostics behind explicit one-time approval. Existing troubleshooting/orchestration behavior remains separate from GHOST.

The local filesystem adapter pins the selected workspace by native directory handle and file identity on qualified local NTFS volumes. It performs bounded listing, reads, search, and edit operations through handle-relative traversal, rejects reparse points and hard-linked files, enforces sensitive-path/content exclusions and established size/context/action limits, and disposes native handles. Workspace read/write operations have no path-based fallback.

The optional standalone GHOST runtime's structured tools are `list_files`, `read_file`, `search_files`, and `propose_edit`. AGENTZERO validates tool schemas, paths, task state and budgets before dispatch. The loop retains the explicit workspace/data disclosure and `SEND` consent, eight model-call ceiling, eight total tool-action ceiling, 12,000-token approximate input limit, 1,800-token output limit, and zero automatic retries. This runtime does not include process execution or test/build verification.

Phase 4 accepts one to five eligible existing/new text-file replacements per proposal. GHOSTZERO displays the complete diff locally and requires exact `APPLY` approval per transaction. The adapter stages and flushes data relative to validated parent handles, saves original bytes/manifest in a user-ACL-protected recovery store outside the workspace (100 MiB, seven-day retention), atomically renames replacements, verifies file identity/hash, and attempts reverse-order rollback on failure. Per-file states distinguish applied, rolled back, and recovery-required results. Cancellation during commit triggers rollback before any subsequent model call. File deletion is not supported.

## Verification

Final regression suites ran under Windows PowerShell 5.1 in both 64-bit and 32-bit processes, with `GROQ_API_KEY` unset and mocked transport:

| Suite | 64-bit | 32-bit |
|---|---:|---:|
| Troubleshooting/orchestration | 42 passed, 0 failed | 42 passed, 0 failed |
| Filesystem and edit security | 46 passed, 0 failed, 0 skipped | 46 passed, 0 failed, 0 skipped |
| GHOST agent and edit transactions | 45 passed, 0 failed | 45 passed, 0 failed |

Coverage includes explicit approval/decline and missing approval, new/existing files, stale-target rejection, multi-file rollback, cancellation during commit, recovery ACL/retention, hard-link edit rejection, malformed edit schemas, resource budgets, and handle/staging cleanup. No live Groq request was made.

Interactive Ctrl+C delivery remains unverified; cancellation-token tests do not establish host console interrupt behavior.

## Security limitations

Workspace identity is pinned and child traversal/edit staging is handle-relative. For existing-file edits, identity and SHA-256 are checked immediately before rename. Windows does not provide an atomic compare-and-swap against the observed target identity/hash, so a narrow concurrent same-user replacement in the final check-to-rename interval remains possible; GHOSTZERO does not claim race-free conditional replacement. The local recovery path/ACL does not defend against privileged or same-user tampering with the recovery hierarchy. Credential scanning is pattern-based and incomplete.

The adapter remains local-NTFS-only and is not a filesystem snapshot against concurrent in-place writes or privileged filesystem interference. Live provider behavior and interactive Ctrl+C remain unverified.

## Phase 6.1: Codex Skill

The instruction-only Skill is `.agents/skills/ghost/SKILL.md`. It defines a portable capability snapshot contract, delegation criteria, and honest sequential role fallback. The adapter is a logical input contract, not executable host-adapter code. Codex remains responsible for native tools, permissions, implementation, and testing.

Codex CLI 0.169.0 explicitly discovered and invoked `$ghost`; its response included the exact first instruction sentence from the Skill. A read-only, three-scenario check classified a local variable rename as simple and direct, an optional parser/caller validation change as moderate and single-owner, and a cross-layer format migration as complex with bounded tasks and dependencies. With `multi_agent_v2` disabled, the complex case used sequential Planner, Analyst, Reviewer, and Integrator passes in the primary agent. This freshly validates the no-delegation and honest sequential-fallback decisions; it does not validate native delegation. Reproduce in the repository with Codex `exec --ephemeral --disable multi_agent_v2 --sandbox read-only`, explicitly invoke `$ghost`, and submit those three scenario descriptions.

Native delegation remains **unverified**. An earlier bounded attempt failed before agent creation with `invalid thread-store request: no rollout found`. A later non-ephemeral check returned a message claiming two specialists had run, but its captured Codex JSON had no spawn event or distinct worker results; its only collaboration event was `wait` with an empty receiver list. This evidence does not establish that agents ran, nor does it establish the cause as an environment limitation. Independent agent creation and parallel execution therefore remain **unknown/not demonstrated**; a feature flag or model assertion is insufficient evidence. Use sequential fallback unless actual host tool calls and collected worker results are observable.

AGENTZERO remains optional for basic Skill use. The standalone Phases 1–4 runtime remains a reference and development/test environment and will not be expanded to compete with host capabilities. Phase 5 remains deferred; Phase 7.1 is implemented in the Skill, while further Phase 7 work remains planned. Unresolved decisions include distribution beyond repository-level Codex Skills, concrete host capability APIs, state ownership/persistence, and comparable cross-host budgets.

## Phase 7.1: orchestration decision workflow

The Skill now orders task understanding, complexity/dependency assessment, primary-agent ownership, delegation value, minimal role selection, bounded handoffs, relevant capability checks, direct/sequential/verified-parallel selection, result reconciliation, and host-native verification. It limits context to relevant evidence and constraints, avoids duplicate inspections, treats optional role lenses as same-agent work, distinguishes observations from assumptions, and reports missing or conflicting findings and unverified checks explicitly. Phase 6 capability states and evidence requirements are unchanged.

Focused scenarios were run with Codex CLI 0.169.0 in read-only mode with `multi_agent_v2` disabled for the invocation. A) local rename: direct; B) coupled parser/caller/test change: one owner; C) cross-layer migration: dependency-ordered sequential plan under one primary owner (rerun after simplifying role guidance); D) unknown capabilities: sequential fallback; E) feature flag/model claim without spawn/result events: no parallel claim; F) conflicting unsupported reports: identify conflict and request only authoritative source/test evidence; G) no test invocation/output: verification unrun and unverified. These were orchestration-reasoning checks, not code execution or test-suite results. Native parallel execution remains unverified; no further delegation troubleshooting was performed.

## Phase 7.2 benchmark and recovery runner

The five-task A/B benchmark is incomplete. The initial run was interrupted before usable per-run results were retained; no benchmark improvement, token savings, or task-quality comparison is claimed.

The Phase 7.2R helper and its synthetic recovery tests are experimental. The recorded synthetic suite result is 8 passed, 0 failed. During the later integration investigation, Codex JSONL event types were observed and assistant prose containing `git status` was classified as non-execution text. The harmless command-execution event failed with access denied in the isolated temporary workspace. The runner source failed parsing in PowerShell 7.7.1 at line 167, and the helper has no process handle or cancellation integration to reliably stop a live Codex run. It is not approved for routine use and must not be used to run the benchmark.

## Scope and storage

Preserve the troubleshooting MVP, Agent Orchestration Prototype, Groq/BYOK, PowerShell 5.1, and 3 GB GHOSTZERO project/dependency footprint ceiling. No dependency was installed, live Groq request made, or Git operation performed. Read-only Codex scenario checks were performed. Phase 5 remains deferred; further Phase 7 work requires separate approval.
