# Technology Stack and Storage Audit

**Updated: 2026-12-21.** This is the recorded runtime/storage audit and implemented Groq baseline. The Phase 2.1 filesystem adapter, Phase 3 GHOST model/tool loop, and Phase 4 controlled edit engine are implemented; later coding-agent components remain planned. Runtime inventory and storage figures below are historical audit results, not re-verified in the Phase 4 task.

## Runtime findings
- **Windows PowerShell 5.1.26100.4652:** installed and used to run the automated suites in both 64-bit and 32-bit processes; built-in HTTPS/JSON and prompt/process commands are present.
- **Python:** Python 3.11 is registered but direct execution was denied. Targeted alternate locations were absent; profile-root enumeration was denied.
- **Node.js:** registry record for 22.20.0; no executable verified.
- **Rust/rustup/Cargo:** not found on PATH.
- npm/pnpm are not on PATH. Existing shared caches remain unchanged.

## Implemented stack: Groq adapter and Phase 3 tools
- **Runtime:** Existing Windows PowerShell 5.1.
- **Provider:** Groq API; direct HTTPS with built-in `Invoke-RestMethod`, no SDK or dependencies.
- **PowerShell 5.1 transport:** Uses `-UseBasicParsing`; temporarily adds TLS 1.2 to process SecurityProtocol flags if missing, then restores the original setting. No machine TLS configuration is changed.
- **Format:** Groq's OpenAI-compatible Chat Completions API, specifically `POST https://api.groq.com/openai/v1/chat/completions`, bearer key, JSON `messages`, non-streaming response read from `choices[0].message.content`. This compatibility is specific to this adapter; it is not a universal provider contract. [Groq API reference](https://console.groq.com/docs/api-reference)
- **Model:** `openai/gpt-oss-120b`. Groq currently lists it as a production model and supports listing hosted models at `https://api.groq.com/openai/v1/models`. The live account's access/rate limits and tool-call compatibility remain unverified; no live request was made. [Groq supported models](https://console.groq.com/docs/models)
- **Key:** Use current-process `GROQ_API_KEY` or masked prompt; never store in files, user/machine environment, logs, output, command arguments, or child process environment. Clear transient plaintext after request. Groq recommends environment variables or a secret manager and prohibits hardcoding. [Groq security onboarding](https://console.groq.com/docs/production-readiness/security-onboarding)
- **Agent loop:** GHOST uses Chat Completions `tools` and structured `tool_calls` for bounded inspection and `propose_edit`. AGENTZERO validates and dispatches these through the Phase 2.1 handle-based adapter; edits display a local diff and require exact per-transaction `APPLY` approval. `Invoke-GroqAnalysis` remains the compatibility path for the troubleshooting MVP and orchestration prototype. No live tool-call API request was made.

## Provider extensibility
Keep the MVP's Groq request/response logic behind a small provider adapter boundary. Future provider configuration should carry provider ID, HTTPS endpoint, model, auth scheme/header, key reference, API format, and provider-specific request/response mapping. Secret values remain separate from non-secret configuration. Add distinct adapters where formats differ. Do not add a provider picker or arbitrary custom endpoints to the MVP. If arbitrary endpoints are later supported, validate HTTPS, destination trust, redirects, and credential forwarding to prevent key exfiltration/SSRF.

## Data and safety
Warn users before sending pasted errors/code or selected project tool results to Groq; send no local history. Groq says inference data is not retained by default, but reliability/abuse investigations may retain inputs and outputs for up to 30 days; account data controls offer ZDR. Verify account setting before any stronger retention claim. [Groq data handling](https://console.groq.com/docs/your-data)
The troubleshooting mode does not enable tools and dispatches only fixed diagnostic IDs after displaying the exact command, purpose, and working directory and receiving one-time `RUN` approval. GHOST has three inspection tools and one edit-proposal tool; no model-directed process execution or build/test capability is implemented.

Request errors are classified by HTTP status, timeout, transport, and local client failure. Diagnostics expose only exception type, status, and sanitized guidance; HTTP response bodies and credential-bearing request material are suppressed. The prior generic network message was a classification defect; the user's original underlying failure remains unverified without an authenticated API request.

## Storage
Project files total 72,095 bytes (about 72.1 kB) across 15 files at this check, excluding Git metadata. The app and test files total 28,534 bytes. Existing PowerShell means no additional runtime/dependency/build install; Groq's remote API adds no local dependency. Existing npm/pnpm caches are not used by this stack and were not cleaned. The project workspace remains well below the 3 GB ceiling.

## Status and open items
The troubleshooting MVP, Agent Orchestration Prototype, local handle-based filesystem adapter, mocked Phase 3 GHOST loop, and Phase 4 controlled editing are implemented. Live Groq tool-calling behavior, account/model/rate access, and interactive Ctrl+C behavior remain unverified. The adapter itself makes no API calls; the GHOST loop sends selected task and tool content only after disclosure and user approval. Process verification, skills, and specialist coding agents remain planned, not implemented. No installation or new dependency is approved.

