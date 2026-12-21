# Development Roadmap

**Status:** Troubleshooting MVP and Agent Orchestration Prototype are implemented. Coding-agent architecture and security requirements are approved; implementation has not started. Live Groq behavior and interactive Ctrl+C delivery/cleanup remain unverified.

## Implemented baseline
1. Windows PowerShell 5.1 CLI, direct Groq adapter, BYOK, multiline troubleshooting input, text-only suggestions, and fixed approval-gated read-only diagnostics.
2. Agent Zero orchestration prototype: three concurrent troubleshooting specialists and one sequential Fix Engineer synthesis; four-request normal-task ceiling.
3. Mock test suite reports 42 passed, 0 failed. No live provider request was made for the latest orchestration verification. Ctrl+C interactive delivery and cleanup remain unverified.

## Approved implementation sequence — not started
1. **Phase 2.1: bounded filesystem adapter.** Explicit workspace selection; Windows canonical-path containment; reject traversal/reparse points; revalidate at access time; bounded listings/search/reads; tests for boundary and size limits.
2. **Phase 2.2: broker and single-agent loop.** GHOST structured tool requests; AGENTZERO policy/state validation; bounded reads and results; hard budget enforcement; no unnecessary calls or automatic retries.
3. **Phase 2.3: diff-based edit engine.** Preview and explicit approval; hash-based concurrent-change detection; staged multi-file edits; verified recovery/rollback and truthful per-file partial-failure reporting.
4. **Phase 2.4: verification engine.** Structured executable/argument requests, no shell intermediary; exact per-run approval; bounded duration/output; test/build results returned to GHOST as untrusted data.
5. **Phase 2.5: skills.** Built-in parser for local `skill.json` and `instructions.md`; explicit selection, review, size limits; no scripts or permission grants.
6. **Phase 2.6: hardening and regression.** PowerShell 5.1 acceptance/security tests, full troubleshooting regression suite, cancellation/recovery tests, documentation/status review. Keep live Groq validation separate and opt-in.
7. **Later:** evaluate specialist coding agents only after the single-agent workflow works; dispatch only independent work. The eight-call per-task cap is a hard ceiling, not a target.

## Approved resource and scope constraints
Retain Groq/BYOK, PowerShell 5.1, built-in facilities, no database, Docker, infrastructure, Rust migration, or new dependencies without justified approval. Preserve existing troubleshooting and orchestration behavior. Maintain the 3 GB total storage ceiling; proposed recovery copies are bounded to 100 MiB/seven days and stored outside the repository. No Phase 2 work is authorized by this roadmap update.

