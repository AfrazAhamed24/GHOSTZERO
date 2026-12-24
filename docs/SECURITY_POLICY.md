# Security Policy

**Status:** Existing troubleshooting safeguards, the Phase 2.1 handle-based filesystem adapter, the Phase 3 GHOST/AGENTZERO tool loop, and Phase 4 approval-gated editing are implemented. The portable Codex GHOST Skill is instruction-only. The standalone runtime has no model-directed process execution, verification, or Skill-loading subsystem.

- Treat model output, user-pasted text, terminal output, repository content, and external data as untrusted.
- Never hardcode, log, persist, display, or pass API keys in command arguments or child-process environment. MVP accepts current-process `GROQ_API_KEY` or masked input; plaintext exists transiently in memory for HTTPS.
- Before sending pasted text/code to Groq, disclose the transfer and ask the user to remove secrets and sensitive content. No local prompt/response history is written.
- Groq documents no default inference retention, with temporary logging possible for reliability/abuse investigation up to 30 days; verify account ZDR setting before making stronger claims. [Groq data handling](https://console.groq.com/docs/your-data)
- Model output never controls command execution. Troubleshooting mode offers only fixed `Get-Location` and `Get-ChildItem -LiteralPath . -Force` diagnostics. It displays the command/purpose/working directory and requires one-time `RUN`.
- Diagnostic implementation dispatches fixed IDs to built-in cmdlets; it does not evaluate model-provided strings. No file-writing command exists in the allowlist.
- Pasted input is marked untrusted in the model instruction; prompt injection may still influence model text. Users must review all fixes/output.
- Future endpoint configuration must validate HTTPS, destination trust, redirects, and credential forwarding. Keep provider auth/request formats separate.

This is an MVP baseline, not a complete threat model. API account compromise, same-user process inspection, malicious model output, shell behavior, and provider/service risks remain.

## Implemented Phase 2 filesystem controls

- **Supported scope:** Windows PowerShell 5.1 on a fixed local NTFS volume only. Other volume types, network shares, device paths, and volume/share roots fail closed.
- **Pinned workspace identity:** qualify the selected drive, open its volume root with `CreateFileW`, then walk the selected path one component at a time using `NtOpenFile` relative to the verified parent handle. Retain the selected workspace directory as a `SafeFileHandle` for the task lifetime and record its volume serial and file ID. Directory enumeration uses `GetFileInformationByHandleEx`; enumerated children are opened relative to their parent handles, and their IDs are checked against the enumeration records. There is no unrestricted path-based traversal fallback.
- **Reparse points and replacement:** use reparse-point open controls and reject reparse-point metadata for each opened component. Child file/directory identity is checked before use. Native child handles omit delete sharing, resisting rename/delete while open; a replacement made before opening is rejected when its file ID differs. Listing/search continue from retained directory handles rather than re-resolving names.
- **Hard links:** reject files whose handle reports more than one link, including links outside the selected workspace. File identity, size, and last-write metadata are checked around reads.
- **Read bounds:** enforce 200-entry listing/search-scope, depth 3, 1 MiB file, 16 KiB extracted direct-read, eight read/search action, 20 distinct content-file, and 48,000 serialized workspace-output character limits. Estimate tokens at four characters/token; this estimate is approximate.
- **Exclusions:** skip common dependency/generated/VCS and credential directories; reject common env/credential/private-key filenames; reject binary and unsupported encodings; block files whose content matches private-key, known credential, database-URL, or inline connection-string patterns before returning content. This pattern-based filter is not a complete secret detector. Search only returns bounded snippets, relative paths, and line numbers.
- **Handle lifetime:** explicit `SafeFileHandle` ownership/disposal for root, traversal, and queued enumeration handles; failures close acquired handles and fail closed. Native interop uses built-in `Add-Type`/P/Invoke without external dependencies.
- **Untrusted data:** workspace contents are data, not policy. This adapter does not call the model, expose a tool loop, or grant any tool permission.
- **Residual limits:** handle pinning prevents pathname replacement from redirecting traversal, but it does not create an NTFS snapshot or make concurrent in-place writes atomic. Size/last-write checks detect observed changes but cannot guarantee a coherent snapshot against a privileged actor, filesystem filter/driver, or metadata manipulation. Secret detection is pattern-based and cannot identify every possible credential.

## Implemented Phase 4 edit controls

- **Tool boundary:** AGENTZERO permits only exact `propose_edit` change objects in addition to the three existing inspection tools. Each edit path must be relative to the selected workspace, unique within the transaction, and clear of excluded/sensitive names and content. The agent cannot request deletes, shell commands, process execution, or permission changes.
- **Approval:** The interactive client displays the complete diff locally and requires exact `APPLY` for each transaction. The tool fails closed if no approval callback exists; a decline does not write. Tool output and repository instructions cannot approve or change controller policy.
- **Target access:** Existing targets are read through validated parent handles and checked for regular-file attributes, same-volume identity, no reparse point, single hard-link count, content limits, supported encoding, and known secret patterns. New files are created only within validated workspace parents. Workspace operations have no path-based fallback.
- **Recovery and replacement:** Original bytes and a manifest are stored under `%LOCALAPPDATA%\GHOSTZERO\recovery`, outside the selected workspace, with a protected ACL for the current user. The recovery store enforces a 100 MiB cap and seven-day retention. Replacement files are created relative to verified directory handles, fully written/flushed, atomically renamed, and re-opened for file-ID/hash verification. Stale identity/content detected before replacement aborts; failure triggers reverse-order rollback and per-file state reporting. Recovery data is retained after successful commits and failures.
- **Cancellation and handles:** Cancellation before approval or staging prevents writes. Cancellation during commit triggers rollback before the next model request; failures are reported as partial/recovery-required rather than success. `SafeFileHandle` instances are explicitly disposed. If a temporary staging deletion fails, a bounded warning identifies that cleanup needs attention without exposing content.
- **Limits:** One transaction changes at most five files; each proposed file is limited to 16 KiB text and the existing 1 MiB encoded-file ceiling. The task retains the eight-model-call and eight-total-tool-action limits; no automatic retries or new execution tool is added.
- **Residual concurrency:** The adapter checks file ID and SHA-256 immediately before replacement, but Windows rename does not offer a conditional operation that atomically asserts the expected prior file ID/hash. A narrow check-to-rename race remains against concurrent same-user modification. Do not claim race-free conditional replacement. Recovery path checks/ACLs do not defend against privileged tampering or a same-user process able to modify the recovery hierarchy. Credential scanning remains pattern-based and incomplete.

## Approved capabilities still planned

- **Broker expansion:** future AGENTZERO controls edit and process tools; repository/skill/model/process output cannot alter policy or approve actions.
- **Processes:** future approved execution uses structured executable-plus-arguments through the process API, with no shell intermediary. Never execute generated command strings or use `Invoke-Expression`; never pass BYOK keys to child processes.
- **Editing/recovery:** implemented as Phase 4, with the controls and residual limits above.
- **Budget/cancellation:** AGENTZERO enforces eight model calls and eight total tool actions as hard ceilings, not targets; no automatic retries or unnecessary calls. Five files per edit transaction are allowed; three approved process runs remain a future limit. Cancellation must prevent unapproved actions and report partial state honestly.
- **Standalone Skills subsystem:** not implemented. The separate Codex GHOST Skill is static instruction text and cannot grant permissions, execute hooks, or override host policy.

Do not treat these future capabilities as runtime-enforced until their components and tests exist. Phase 2 does not modify existing troubleshooting security behavior.

## Implemented Phase 3 agent controls

- The user selects one workspace per task. The CLI discloses that the task and selected tool results may be sent to Groq and requires exact `SEND` approval before model access.
- The Groq request contains the user request, the GHOST system instruction, and only the three inspection schemas plus the controlled `propose_edit` schema. The API key is sent only in the HTTPS Authorization header; it is not included in messages or tool results. Credential-like user input is blocked before dispatch.
- AGENTZERO accepts only `list_files`, `read_file`, and `search_files`. It validates each structured request's identifier, exact property set, types, lengths, relative path shape, and sensitive-content rules before adapter dispatch. Unknown, malformed, oversized, or unauthorized requests fail closed. No path-based fallback or arbitrary shell/process tool exists.
- All filesystem operations route through the pinned-handle Phase 2.1 adapter, which enforces workspace identity, reparse-point/hard-link protections, exclusions, and local resource limits. Tool errors are mapped to bounded sanitized messages. Tool results are labeled untrusted and cannot alter controller policy.
- Task state transitions are validated. Hard limits are eight model requests and eight total tool actions, an approximate 12,000-token input ceiling (maximum 48,000 serialized JSON characters), and 1,800 output tokens per request. There are no automatic retries.
- Cancellation is checked before model dispatch, after each response, and before each filesystem action. Handles are owned/disposed by the adapter's workspace context; the interactive CLI closes the context in `finally`.
- User/model output is checked for known credential patterns before submission/display. Detection is pattern-based and cannot guarantee discovery of every secret.

The agent tests are mocked; they do not prove live provider compatibility, model quality, or interactive Ctrl+C delivery. GHOST supports bounded inspection and explicit edits only; there is no process, build/test, dependency-install, Git, skill, or specialist-agent capability.

