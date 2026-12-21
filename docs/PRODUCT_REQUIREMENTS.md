# Product Requirements

**Status: Iterations 1–3 are implemented in the single-request CLI. Terminal-first multi-agent troubleshooting is an approved product direction; the architecture in this document is PROPOSED and not implemented.**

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
- Display an error explanation, root cause (or state that it is undetermined), likely causes as hypotheses, recommended fixes, and an optional corrected snippet/code diff as text. Identify language/tool context only when the supplied evidence supports it. Never modify files.
- Handle empty/oversized input and unexpected API response shapes with clear, sanitized messages; preserve multiline input and response content.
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

## Excluded from the current single-request MVP
Desktop, database, Docker, local LLM, multi-agent, file editing, automatic terminal capture, persistent history, Git automation, SDKs, and additional MVP providers.

## Approved next product direction: multi-agent troubleshooting CLI

The next product milestone evolves the existing CLI into a real multi-agent troubleshooting command center. It keeps PowerShell 5.1, Groq, the approved model, BYOK, text-only suggestions, and the fixed approval-based diagnostics. It does not add a GUI, database, tools, file access, or command execution.

### Proposed responsibilities and contracts
- **Agent Zero (local orchestrator):** owns the task state and original user input, dispatches work, records actual agent outcomes, and assembles the final view. It is deterministic application code and does not need a separate model call.
- **Code Analyst:** reports language/context signals, error meaning, evidence in the supplied text, and unknowns.
- **Runtime Expert:** reports runtime, environment, configuration, and execution hypotheses grounded in supplied text; it does not inspect the machine.
- **Dependency Agent:** reports package/version/dependency evidence and safe verification guidance from supplied text; it does not inspect manifests or install anything.
- **Fix Engineer:** reviews the original input and completed specialist reports, reconciles conflicts, states confidence and risks, and returns the existing troubleshooting sections plus optional code text. It never edits files or runs commands.

For consistent handoffs, specialist reports should use plain-text headings `Evidence`, `Findings`, `Unknowns`, and `Risks`. They receive the same untrusted original input and cannot call tools. The Fix Engineer receives that input plus only completed specialist reports and explicit failed/skipped status metadata. The final answer retains Error explanation, Root cause, Likely causes, Recommended fixes, and Optional corrected code/diff.

### Proposed orchestration
Agent Zero starts the three independent specialist requests concurrently in in-process PowerShell runspaces. Once all settle, it starts one Fix Engineer request. Agent Zero validates outcome states and presents the Fix Engineer result with a compact state summary. This is four model requests per task, with two latency waves; it avoids a separate Agent Zero planning/consolidation request. A sequential fallback or a different runspace strategy remains pending a Windows PowerShell 5.1 prototype.

Every agent starts `IDLE`, becomes `RUNNING` only when dispatched, then becomes `COMPLETED` only after a valid nonempty response, or `FAILED` on sanitized request/response failure. `SKIPPED` means no request was dispatched (for example, cancellation); it must never imply completion. The Fix Engineer is skipped if no specialist completed. Partial specialist failure may proceed with available reports only if the final answer clearly discloses missing agents. Final synthesis failure must be shown as `FAILED`, not replaced with fabricated results.

The task-level Agent Zero state is `RUNNING` while coordinating, `COMPLETED` after it presents either a valid consolidated report or an explicit truthful failure summary, and `FAILED` only if the controller cannot present a valid outcome. Fix Engineer state reflects its own request and validation. A completed task may therefore contain a failed specialist, which must remain visible.

### API and latency budget (proposal)
The three specialist prompts repeat the input, so input tokens are sent about three times; synthesis adds the specialist outputs and original context. Proposed output caps are 600 tokens per specialist and 1,200 for Fix Engineer (up to 3,000 generated tokens versus the current 1,800 cap). With the current 60-second per-request timeout, concurrent specialists plus synthesis have a nominal worst-case of about 120 seconds plus overhead; sequential execution could approach 240 seconds. These are configured ceilings, not expected latency or billing estimates. Rate limits and account usage need live-key validation.

### Command-center interaction
Show actual Agent Zero and agent state transitions without animation. Use restrained terminal styling and plain-text fallback. Report a specialist as complete only after response validation. After one result, offer a simple `Analyze another issue?` interaction without writing history; session-key lifetime and user opt-out behavior need validation.

Terminal colors should be optional cyan/purple accents on the user's existing terminal background. GHOSTZERO should not set or alter terminal background/theme; use clear text labels and spacing when color is unavailable or output is redirected. Avoid decorative ASCII art.

