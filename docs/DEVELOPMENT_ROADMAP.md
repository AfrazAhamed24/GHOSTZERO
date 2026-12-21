# Development Roadmap

**Status: Iterations 1–3 are implemented. The approved next product direction is a multi-agent CLI; its architecture is proposed, and no multi-agent code has been started. Live provider verification remains outstanding.**

1. **MVP requirements and stack:** Approved for implementation: Windows PowerShell 5.1, Groq first provider, BYOK, no dependencies, and fixed read-only diagnostics.
2. **Minimal implementation:** CLI, Groq adapter, multiline input, analysis display, and allowlisted diagnostic gate added.
3. **Verification:** Iteration 3's dependency-free suite reports 31 passed, 0 failed, including input/output, error classification, security, and diagnostic tests. Live Groq analysis remains unverified because no process key is available in this environment.
4. **Next:** Review and approve or revise the proposed multi-agent architecture. Only after design approval, prototype in-process runspaces with fake transports; live Groq/account validation remains a separate user-key task.
5. **Iteration 4 proposal — orchestration spike:** prototype three concurrent in-process PowerShell 5.1 runspaces with mock transports; verify state transitions, cancellation behavior, TLS restoration, and no child-process/key exposure.
6. **Iteration 5 proposal — agent contracts:** implement role-specific Code Analyst, Runtime Expert, and Dependency Agent requests with bounded reports and correct partial failure states.
7. **Iteration 6 proposal — synthesis and command center:** add the Fix Engineer call, Agent Zero final status/consolidation, plain terminal state display, and a no-history follow-up loop; retain all existing safety gates.
8. **Verification:** add deterministic concurrency/state/error tests, rerun all existing tests, inspect security-sensitive paths, then perform live usage/latency validation only with the user's trusted key process.
9. **Further provider support:** remains separately scoped; each provider must have its own auth and API-format mapping.

No desktop, database, Docker, or local LLM is in the current CLI target. Agent architecture and schedule remain subject to the documented proposal and implementation review.

