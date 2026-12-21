# GHOSTZERO

**The Control Plane for Autonomous Development.**

GHOSTZERO is a lightweight PowerShell 5.1 terminal coding agent. GHOST uses Groq with a deterministic AGENTZERO controller to inspect a user-selected project through bounded, read-only filesystem tools. It does not edit files or execute commands. The existing troubleshooting MVP remains available separately.

## Run

Run the GHOST project agent in a PowerShell session where script execution is permitted:

```powershell
.\ghostzero.ps1
```

The current environment blocks script files under its execution policy. For a one-process launch only, after reviewing the script:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\ghostzero.ps1
```

This does not change the machine's persistent policy; a Group Policy may still block it. Select a workspace, review the data disclosure, enter a task, and type `SEND` to approve sending the request and tool-returned project content to Groq. Supply `GROQ_API_KEY` in the current process or enter the key at the masked prompt. Never put a real key in a command line or source file. The agent can only list, read eligible text files, and search within the selected local NTFS workspace.

To use the preserved troubleshooting MVP instead:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\ghostzero.ps1 -Mode Troubleshoot
```

It accepts pasted terminal errors and optional code, then offers the existing fixed read-only diagnostics behind one-time approval. Review all AI-generated content.

## Test

Run the dependency-free checks:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhostZeroTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhostZeroFilesystemTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Invoke-GhostZeroAgentTests.ps1
```

The agent suite uses mocked transport and temporary local fixtures; it makes no API calls. The troubleshooting suite's live check runs only when `GROQ_API_KEY` is already present in the process. Tests never print the key.

## Read-only workspace foundation

Phase 3 connects GHOST to the Phase 2.1 bounded filesystem adapter through structured Groq tool calls validated by AGENTZERO. To use the adapter directly, dot-source the script without starting the agent UI, select one workspace, and call its read-only functions:

```powershell
. .\ghostzero.ps1 -NoStart
$workspace = Select-GhostWorkspace
Get-GhostWorkspaceListing -Workspace $workspace -Recurse
Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'src\app.ps1'
Search-GhostWorkspaceText -Workspace $workspace -RelativePath 'src' -Query 'setting'
Close-GhostWorkspaceContext -Workspace $workspace
```

The adapter enforces its workspace and resource limits locally. It does not edit files or execute commands.

## Scope and storage

The agent and troubleshooting MVP use Groq's Chat Completions API and `openai/gpt-oss-120b`. No SDK or package installation is required. File editing, approved process execution, verification, skills, and coding-specialist agents remain future work. See [Product Requirements](docs/PRODUCT_REQUIREMENTS.md), [Security Policy](docs/SECURITY_POLICY.md), and [Current Status](docs/CURRENT_STATUS.md).

The strict project storage ceiling is 3 GB. This workspace and the implementation are small; shared machine package caches are not used or modified.

