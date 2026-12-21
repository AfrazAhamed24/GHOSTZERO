# Development Roadmap

**Status:** Troubleshooting MVP, Agent Orchestration Prototype, Phase 2.1 handle-based filesystem adapter, and Phase 3 read-only GHOST model/tool loop are implemented. Live Groq tool-calling behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Implemented baseline
1. Windows PowerShell 5.1 CLI, direct Groq adapter, BYOK, multiline troubleshooting input, text-only suggestions, and fixed approval-gated read-only diagnostics.
2. Agent Zero orchestration prototype: three concurrent troubleshooting specialists and one sequential Fix Engineer synthesis; four-request normal-task ceiling.
3. Mock test suite reports 42 passed, 0 failed. No live provider request was made for the latest orchestration verification. Ctrl+C interactive delivery and cleanup remain unverified.

## Phase 2 and Phase 3 status
1. **Phase 2: bounded filesystem adapter — COMPLETE.** Explicit workspace selection, exclusions, bounded read/list/search, local tests. No model integration.
2. **Phase 2.1: handle-based workspace security — COMPLETE.** Pin the selected root by native handle and file identity; enumerate directories and open children relative to verified parent handles; reject reparse points and multiply hard-linked files; fail closed outside fixed local NTFS. No path-based fallback.
3. **Phase 3: GHOST read-only agent loop — IMPLEMENTED.** Groq tool-call requests are validated by deterministic AGENTZERO and routed only to the existing list/read/search adapter functions. Explicit workspace disclosure and `SEND` consent, strict schemas/relative paths, state transitions, cancellation, eight model-call/eight filesystem-action ceilings, 12,000-token input estimate, 1,800-token output cap, and no retries. Mocked suite: 28 passed, 0 failed on both 32-bit and 64-bit Windows PowerShell 5.1.
4. **Phase 2.2: broker and single-agent loop — COMPLETE by Phase 3 implementation.** Broker has no edit or process capability.
5. **Phase 2.3: diff-based edit engine — NOT STARTED.** Preview/approval, hash-based concurrent-change detection, staged multi-file edits, verified recovery/rollback, truthful partial-failure reporting.
6. **Phase 2.4: verification engine — NOT STARTED.** Structured executable/argument requests without shell intermediary; exact per-run approval; bounded duration/output; test/build results returned as untrusted data.
7. **Phase 2.5: skills — NOT STARTED.** Built-in parser for local `skill.json` and `instructions.md`; explicit selection/review; no scripts or permission grants.
8. **Regression and hardening:** agent suite 28/28, filesystem suite 44/44, and troubleshooting/orchestration suite 42/42 passed on both 32-bit and 64-bit Windows PowerShell 5.1. Live Groq validation remains separate and opt-in.
9. **Later:** evaluate specialist coding agents only after the single-agent workflow works; dispatch only independent work. The eight-call per-task cap is a hard ceiling, not a target.

## Approved resource and scope constraints
Retain Groq/BYOK, PowerShell 5.1, built-in facilities, no database, Docker, infrastructure, Rust migration, or new dependencies without justified approval. Preserve existing troubleshooting and orchestration behavior. Maintain the 3 GB total storage ceiling; future recovery copies are bounded to 100 MiB/seven days and stored outside the repository. Phase 3 currently remains read-only; do not proceed to editing, process execution, verification, skills, or coding-specialist agents without explicit approval.

