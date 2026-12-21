# Product Requirements

**Status: MVP scope approved; implementation is in progress. Provider and interaction details follow the approved implementation request.**

## MVP
A Windows PowerShell 5.1 CLI accepts pasted terminal error text and optional user-provided code, requests an AI explanation from Groq, and displays suggestions without changing files.

### Provider and API
- Groq is the first and only MVP provider.
- Use the direct HTTPS Chat Completions API at `https://api.groq.com/openai/v1/chat/completions`, via built-in PowerShell commands. No SDK/dependencies.
- Model: `openai/gpt-oss-120b`; verify access using the user's own key when available.
- Use Bearer auth, JSON messages, non-streaming responses. Do not enable tools or server-side code execution.
- Keep provider-specific request/response mapping behind a small adapter boundary.

### BYOK
Use the current-process `GROQ_API_KEY` or a masked key prompt. Never hardcode, log, persist, place in command arguments, or pass to child processes. Key material is transient plaintext in memory for HTTPS only; clear references after use.

### Input and response
- User types/pastes an error and optional related code; terminate multiline input with `:done`.
- No automatic terminal capture, workspace scan, or source-file reads.
- Display explanation, likely causes as hypotheses, suggested fixes, and optional code diff as text. Never modify files.
- Treat pasted material and model output as untrusted.

### Diagnostics
The AI cannot execute or generate executable commands for GHOSTZERO. Offer only these fixed read-only diagnostics:
1. `Get-Location` — show current working directory.
2. `Get-ChildItem -LiteralPath . -Force` — list current-directory entries.

Before either runs, display the exact command, purpose, and working directory. Ask for `RUN` to approve that one command once; any other input cancels. Show output. No file-writing or arbitrary commands.

### Data handling
Before first request, disclose that pasted content is sent to Groq and ask users to remove secrets/sensitive data. Do not keep local prompts, responses, or history. Groq documents no default inference data retention, with temporary reliability/abuse logs possible for up to 30 days; do not promise zero retention unless the user's setting is verified. [Groq data handling](https://console.groq.com/docs/your-data)

## Future public-user provider direction
Public users should be able to configure their preferred supported provider and supply their own key. A provider configuration should distinguish provider ID, HTTPS endpoint, model, authentication scheme/header, secret reference, API format, and request/response adapter. Do not assume API formats match. Multiple providers, provider picker, and arbitrary endpoints are future work.

## Demo path
Paste a missing `settings.json` error and the line `$config = Get-Content .\settings.json | ConvertFrom-Json`, ending with `:done`. Review the explanation, likely causes, and text-only guard suggestion. Optionally approve the fixed directory listing to check whether the file exists. No file changes or further actions occur.

## Excluded
Desktop, database, Docker, local LLM, multi-agent, file editing, automatic terminal capture, persistent history, Git automation, SDKs, and additional MVP providers.

