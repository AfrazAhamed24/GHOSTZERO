# System Architecture

**MVP baseline:** Windows PowerShell 5.1 CLI using built-in cmdlets. The implementation is a script with no package, database, service, or generated binary.

## MVP flow
1. Obtain a Groq API key from current-process environment or masked input.
2. Get error/code text directly from the user; do not read workspace files.
3. Send one HTTPS Chat Completions request through a Groq-specific adapter.
4. Display explanation, likely causes, fixes, and optional text diff.
5. Offer only fixed read-only diagnostics; display command, purpose, and working directory, and require one-time approval.

Model content is untrusted and never passed to a shell. The allowlisted diagnostic dispatcher maps fixed IDs to built-in PowerShell commands; it does not evaluate AI text. The MVP does not persist credentials, prompts, responses, or history, and never modifies user files.

## Provider boundary
The MVP adapter contains Groq's endpoint, Bearer authentication, model setting, request construction, and response parsing. Future supported providers may configure endpoint, model, auth, key reference, and API format, with provider-specific adapters. Do not assume protocol compatibility. Provider picker and arbitrary endpoints are outside MVP; future custom endpoints need destination and credential-forwarding safeguards.

## Limits and open risks
The first MVP is Windows-only. PowerShell quoting, execution policy, command side effects, provider data retention, and account/rate availability require review. This baseline does not approve a multi-agent, desktop, database, or cross-platform architecture.

