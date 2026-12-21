# Testing Strategy

## Run the suite

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhostZeroTests.ps1
```

The execution-policy override is process-only. The suite uses built-in PowerShell/.NET and mocked transports; it does not require a key or make live model requests.

## Latest verified result

**42 passed, 0 failed.** Live Groq orchestration was blocked because `GROQ_API_KEY` was absent from the process.

Coverage includes:

- Existing startup, multiline input/sentinel, whitespace and size validation, provider request payload, prompt structure, malformed responses, UTF-8 output, and exact Unicode/multiline text preservation.
- Existing HTTP/authentication/rate-limit/provider/timeout/network classification, status extraction, suppression of response bodies and credential-like text, and TLS restoration.
- Three specialist transports reach a barrier concurrently; all specialist states and successful findings are collected, and Fix Engineer receives those findings.
- Specialist output ceiling of 600 tokens, synthesis ceiling of 1,200, and four request attempts on a normal successful task.
- One and two specialist failures with explicit missing-agent context; all specialists failing skips synthesis; synthesis failure does not fabricate a final report.
- Pre-dispatch cancellation, cancellation during dispatched work, wave timeout, pipeline/pool cleanup, TLS restoration, and a successful wave after prior cancel/timeout cleanup.
- Existing exact approval, cancellation, allowlist enforcement, and read-only diagnostic behavior.

These are mocked orchestration results. They do not establish Groq account entitlement, real model response quality, provider-side concurrency/rate-limit behavior, or live network timeout cancellation. A manual pseudo-terminal attempt ran delayed mock requests and sent the Ctrl+C control character, but the host did not deliver it as a PowerShell console interrupt. The task completed normally and reported four completed agents. This did not validate interactive cancellation or cleanup; a real Windows console Ctrl+C test is still required.

## Security and side effects

Tests use synthetic keys and transports. The key is passed to the provider adapter but must not enter prompt or JSON request body. Workers have no file or command access. No test executes model-generated commands, writes logs, or changes user files. Diagnostic tests exercise only the fixed allowlist and exact approval gate.

## Regression policy

Run the full suite after implementation changes. Add a focused mock regression for each new state transition, error path, or security boundary, then run the full suite again. Report live API checks separately from mocked tests.
