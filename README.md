# GHOSTZERO

**The Control Plane for Autonomous Development.**

GHOSTZERO is a lightweight PowerShell 5.1 CLI for explaining pasted terminal errors with Groq. It can suggest code changes as text and offers two fixed read-only diagnostics behind explicit approval. It never edits user files.

## Run

In a PowerShell session where script execution is permitted:

```powershell
.\ghostzero.ps1
```

The current environment blocks script files under its execution policy. For a one-process launch only, after reviewing the script:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\ghostzero.ps1
```

This does not change the machine's persistent policy; a Group Policy may still block it. Supply `GROQ_API_KEY` in the current process or enter the key at the masked prompt. Never put a real key in a command line or source file.

Type `SEND` after reviewing the data notice. Paste the terminal error and optional related code, keeping the original line breaks, then enter `:done` on its own line. Groq requests can take up to 60 seconds; GHOSTZERO does not show a simulated progress bar. Review the returned explanation and suggestions. The optional diagnostics are read-only; press Enter to skip or type `RUN` to approve the displayed diagnostic once.

## Test

Run the dependency-free checks:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhostZeroTests.ps1
```

A live API/error-analysis check runs only when `GROQ_API_KEY` is already present in the process. The test never prints the key.

## Scope and storage

The MVP uses Groq's Chat Completions API and `openai/gpt-oss-120b`. No SDK or package installation is required. The public BYOK provider abstraction remains future work. See [Product Requirements](docs/PRODUCT_REQUIREMENTS.md), [Security Policy](docs/SECURITY_POLICY.md), and [Current Status](docs/CURRENT_STATUS.md).

The strict project storage ceiling is 3 GB. This workspace and the implementation are small; shared machine package caches are not used or modified.

