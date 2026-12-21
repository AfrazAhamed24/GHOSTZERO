# System Architecture

## Current implementation

GHOSTZERO remains a Windows PowerShell 5.1 CLI using built-in facilities and direct HTTPS to Groq with `openai/gpt-oss-120b`. It accepts pasted error/code text, returns text-only troubleshooting suggestions, and exposes only fixed read-only diagnostics behind explicit approval. It does not inspect user files, persist task data, or execute model output.

## Agent orchestration prototype

```text
Developer input
      |
Agent Zero (local task/context/state controller; no LLM call)
      |
      +-- Code Analyst -------+
      +-- Runtime Expert -----+-- concurrent runspace wave
      +-- Dependency Agent ---+
                 |
          Fix Engineer (one sequential synthesis request)
                 |
       Agent Zero validates and renders the result
```

Agent Zero owns a transient in-memory task object, dispatches the three independent specialist requests through a built-in `RunspacePool` capped at three workers, collects each response independently, and then performs at most one Fix Engineer request. No external orchestrator, child process, SDK, provider, or persistent state is introduced.

### Agent responsibilities and communication

- **Code Analyst:** interprets the supplied error/code and reports language-specific evidence, findings, unknowns, and risks.
- **Runtime Expert:** examines only supplied evidence for runtime, environment, execution, and configuration causes.
- **Dependency Agent:** examines supplied evidence for packages, dependency conflicts, and versions, and suggests verification steps as descriptions.
- **Fix Engineer:** receives original user input, only successfully completed specialist reports, and explicit states for unavailable agents. It reconciles conflicts and returns the unified troubleshooting sections.
- **Agent Zero:** coordinates, counts dispatched request attempts, tracks states, handles partial results and cancellation, and renders only an actually returned synthesis.

Workers receive only the user-provided text, their role prompt, the API key needed for the HTTPS request, and the existing provider adapter. They have no file or command tools. The key is not placed in prompt or request-body JSON. The key remains in process memory.

### States and failure behavior

- `IDLE`: planned and not dispatched.
- `RUNNING`: `BeginInvoke` successfully started the request pipeline.
- `COMPLETED`: request and response-shape validation returned nonempty text.
- `FAILED`: dispatched work failed, timed out, was interrupted, or returned an invalid result.
- `SKIPPED`: the request was not dispatched or a later stage was intentionally omitted.

Three successful specialists proceed to normal synthesis. One or two successful specialists proceed with explicit missing-agent states in synthesis input. If none succeeds, Fix Engineer is skipped and Agent Zero returns a failure message without inventing findings. Synthesis failure is marked `FAILED`; no final report is fabricated. Cancellation before dispatch skips specialists; cancellation after dispatch stops pending pipelines and skips synthesis.

### API and timing budget

At most four model request attempts per task: three first-wave specialist calls and one second-wave synthesis call. Specialists each use a 600-token completion ceiling; synthesis uses 1,200, for a 3,000-token combined ceiling. The specialist wave defaults to a 70-second timeout (configurable to 1–180 seconds); the existing Groq HTTP request timeout is 60 seconds. Thus the design has parallel first-wave latency plus synthesis latency, not three serial specialist latencies. There are no automatic retries.

### Runspace and TLS safety

The parent thread creates and owns the pool and PowerShell pipelines, polls completed handles, processes results, and updates state. Workers do not mutate shared task state. Each request uses its own pipeline and response object. The process-wide `ServicePointManager.SecurityProtocol` is augmented with TLS 1.2 once before the wave and restored in `finally` after pipeline/pool cleanup. Pipeline stop and disposal are attempted on cancellation and timeout. An in-flight HTTPS operation may not respond to cancellation immediately; cleanup is best-effort.

## Existing security boundaries

BYOK remains process environment or masked input. Credentials, request headers, and response bodies are not logged. No agent reads files or executes commands. Model-generated text cannot be passed to a shell. Only the existing fixed read-only diagnostic allowlist is dispatchable, with exact command display and explicit one-time approval. No user files are modified.

## Provider boundary and future work

The current provider adapter is Groq-specific. Future BYOK providers remain a separate direction and must account for provider-specific endpoint, authentication, and API formats. This prototype does not add provider selection, custom endpoints, GUI, database, local model, Docker, or cross-platform support.
