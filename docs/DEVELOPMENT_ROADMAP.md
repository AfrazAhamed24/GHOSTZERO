# Development Roadmap

**Status:** Troubleshooting MVP, Agent Orchestration Prototype, Phase 2 local read-only filesystem adapter, and Phase 2.1 handle-based workspace hardening are implemented. The GHOST model/tool loop and later coding-agent features have not started. Live Groq behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Implemented baseline
1. Windows PowerShell 5.1 CLI, direct Groq adapter, BYOK, multiline troubleshooting input, text-only suggestions, and fixed approval-gated read-only diagnostics.
2. Agent Zero orchestration prototype: three concurrent troubleshooting specialists and one sequential Fix Engineer synthesis; four-request normal-task ceiling.
3. Mock test suite reports 42 passed, 0 failed. No live provider request was made for the latest orchestration verification. Ctrl+C interactive delivery and cleanup remain unverified.

## Phase 2 status and remaining sequence
1. **Phase 2: bounded filesystem adapter — COMPLETE.** Explicit workspace selection, exclusions, bounded read/list/search, local tests. No model integration.
2. **Phase 2.1: handle-based workspace security — COMPLETE.** Pin the selected root by native handle and file identity; enumerate directories and open children relative to verified parent handles; reject reparse points and multiply hard-linked files; fail closed outside fixed local NTFS. No path-based fallback.
3. **Phase 2.2: broker and single-agent loop — NOT STARTED.** GHOST structured tool requests; AGENTZERO policy/state validation; bounded reads/results; hard budget enforcement; no unnecessary calls or automatic retries.
4. **Phase 2.3: diff-based edit engine — NOT STARTED.** Preview/approval, hash-based concurrent-change detection, staged multi-file edits, verified recovery/rollback, truthful partial-failure reporting.
5. **Phase 2.4: verification engine — NOT STARTED.** Structured executable/argument requests without shell intermediary; exact per-run approval; bounded duration/output; test/build results returned as untrusted data.
6. **Phase 2.5: skills — NOT STARTED.** Built-in parser for local `skill.json` and `instructions.md`; explicit selection/review; no scripts or permission grants.
7. **Phase 2.6: hardening and regression — CURRENT BASELINE VERIFIED.** On both 64-bit and 32-bit Windows PowerShell 5.1.26100.4652: filesystem suite 42 passed, 0 failed, 0 skipped; existing regression suite 42 passed, 0 failed. Continue acceptance/security testing for later milestones; live Groq validation remains separate and opt-in.
8. **Later:** evaluate specialist coding agents only after the single-agent workflow works; dispatch only independent work. The eight-call per-task cap is a hard ceiling, not a target.

## Approved resource and scope constraints
Retain Groq/BYOK, PowerShell 5.1, built-in facilities, no database, Docker, infrastructure, Rust migration, or new dependencies without justified approval. Preserve existing troubleshooting and orchestration behavior. Maintain the 3 GB total storage ceiling; future recovery copies are bounded to 100 MiB/seven days and stored outside the repository. Stop after Phase 2; do not begin Phase 3 without explicit approval.

