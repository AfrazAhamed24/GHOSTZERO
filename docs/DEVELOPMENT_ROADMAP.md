# Development Roadmap

**Status: MVP implementation is underway; live provider verification remains blocked.**

1. **MVP requirements and stack:** Approved for implementation: Windows PowerShell 5.1, Groq first provider, BYOK, no dependencies, and fixed read-only diagnostics.
2. **Minimal implementation:** CLI, Groq adapter, multiline input, analysis display, and allowlisted diagnostic gate added.
3. **Verification:** 11 built-in checks pass. CLI startup/consent cancellation passes. Live Groq analysis has not run because the process has no `GROQ_API_KEY`, and endpoint connectivity could not be verified in this environment.
4. **Next:** Run the live test locally with the user's key in the process environment; resolve execution-policy launch guidance and review command safety.
5. **Further provider support:** Add only after the MVP is verified and separately approved; each provider must have its own auth and API-format mapping.

No desktop, database, Docker, local LLM, or multi-agent work is in the MVP.

