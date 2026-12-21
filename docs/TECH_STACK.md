# Technology Stack and Storage Audit

**Updated: 2026-12-21.** This is the recorded runtime/storage audit and implemented Groq baseline. The coding-agent architecture is approved but planned; no Phase 2 implementation has started. Runtime inventory and storage figures below are historical audit results, not re-verified in the documentation-alignment task.

## Runtime findings
- **Windows PowerShell 5.1.26100.4652:** available in the current session; built-in HTTPS/JSON and prompt/process commands are present.
- **Python:** Python 3.11 is registered but direct execution was denied. Targeted alternate locations were absent; profile-root enumeration was denied.
- **Node.js:** registry record for 22.20.0; no executable verified.
- **Rust/rustup/Cargo:** not found on PATH.
- npm/pnpm are not on PATH. Existing shared caches remain unchanged.

## Implemented MVP stack: Groq adapter
- **Runtime:** Existing Windows PowerShell 5.1.
- **Provider:** Groq API; direct HTTPS with built-in `Invoke-RestMethod`, no SDK or dependencies.
- **PowerShell 5.1 transport:** Uses `-UseBasicParsing`; temporarily adds TLS 1.2 to process SecurityProtocol flags if missing, then restores the original setting. No machine TLS configuration is changed.
- **Format:** Groq's OpenAI-compatible Chat Completions API, specifically `POST https://api.groq.com/openai/v1/chat/completions`, bearer key, JSON `messages`, non-streaming response read from `choices[0].message.content`. This compatibility is specific to this adapter; it is not a universal provider contract. [Groq API reference](https://console.groq.com/docs/api-reference)
- **Model:** `openai/gpt-oss-120b`. Groq currently lists it as a production model and supports listing hosted models at `https://api.groq.com/openai/v1/models`. The live account's access/rate limits cannot be verified without using the user's key; verify before implementation. [Groq supported models](https://console.groq.com/docs/models)
- **Key:** Use current-process `GROQ_API_KEY` or masked prompt; never store in files, user/machine environment, logs, output, command arguments, or child process environment. Clear transient plaintext after request. Groq recommends environment variables or a secret manager and prohibits hardcoding. [Groq security onboarding](https://console.groq.com/docs/production-readiness/security-onboarding)

## Provider extensibility
Keep the MVP's Groq request/response logic behind a small provider adapter boundary. Future provider configuration should carry provider ID, HTTPS endpoint, model, auth scheme/header, key reference, API format, and provider-specific request/response mapping. Secret values remain separate from non-secret configuration. Add distinct adapters where formats differ. Do not add a provider picker or arbitrary custom endpoints to the MVP. If arbitrary endpoints are later supported, validate HTTPS, destination trust, redirects, and credential forwarding to prevent key exfiltration/SSRF.

## Data and safety
Warn users before sending pasted errors/code to Groq; send no local history. Groq says inference data is not retained by default, but reliability/abuse investigations may retain inputs and outputs for up to 30 days; account data controls offer ZDR. Verify account setting before any stronger retention claim. [Groq data handling](https://console.groq.com/docs/your-data)
The implemented MVP does not enable provider-side model tools and dispatches only fixed diagnostic IDs after displaying the exact command, purpose, and working directory and receiving one-time `RUN` approval. The approved coding-agent broker/process requirements are documented separately and are not implemented here.

Request errors are classified by HTTP status, timeout, transport, and local client failure. Diagnostics expose only exception type, status, and sanitized guidance; HTTP response bodies and credential-bearing request material are suppressed. The prior generic network message was a classification defect; the user's original underlying failure remains unverified without an authenticated API request.

## Storage
Project files total 72,095 bytes (about 72.1 kB) across 15 files at this check, excluding Git metadata. The app and test files total 28,534 bytes. Existing PowerShell means no additional runtime/dependency/build install; Groq's remote API adds no local dependency. Existing npm/pnpm caches are not used by this stack and were not cleaned. The project workspace remains well below the 3 GB ceiling.

## Status and open items
The existing troubleshooting MVP and Agent Orchestration Prototype are implemented. Their live Groq behavior, account/model/rate access, and interactive Ctrl+C behavior remain unverified. The approved coding-agent design is documented in `PRODUCT_REQUIREMENTS.md`, `SYSTEM_ARCHITECTURE.md`, and `SECURITY_POLICY.md`; filesystem access, the coding-agent tool loop, editing, verification, and skills are planned, not implemented. Phase 2 must not start without explicit implementation authorization. No installation or new dependency is approved.

