# Testing Strategy

**Status: Dependency-free automated checks pass; authenticated Groq behavior is unverified.**

## Command

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhostZeroTests.ps1
```

The execution-policy override applies to this process only. No persistent policy was changed.

## Latest results
- **20 passed, 0 failed.**
- Covers CLI banner, multiline sentinel, request endpoint/model/auth/JSON and non-streaming response, mocked success, HTTP status classification (400, 401, 403, 408, 429, 503), wrapped response status extraction, timeout, connection failure, response-body/credential-like-text suppression, command approval/cancel/allowlist, and an approved read-only diagnostic.
- TLS 1.2 is enabled for the request only if needed and the original process setting is restored; the request uses PowerShell 5.1 `-UseBasicParsing`.
- **Live Groq request: SKIPPED** because `GROQ_API_KEY` is absent. Do not treat mocks as provider verification.
- User reports DNS, TCP/443, and root HTTPS work; the API endpoint, request, auth, and model entitlement remain unverified.

## Failure diagnosis
Previous behavior returned “Could not reach Groq” for any exception that yielded no extracted status, including local errors and timeouts. That generic classification was defective. The revised path reports only safe exception type, HTTP status, and sanitized category text; it suppresses response bodies, request bodies, headers, and credentials.

The underlying cause of the user's original failure remains unknown until a real authenticated request yields sanitized diagnostics.

## Security and side effects
No key was read, printed, or written. No test logs were written to the workspace. HTTP errors in automated tests are mocked; no model-generated commands run. To perform the live check, run locally in a trusted console with the process key set or use the app's masked prompt. Share only the sanitized result.

