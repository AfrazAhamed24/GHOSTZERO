# Security Policy

**Status:** Existing troubleshooting safeguards and the Phase 2 local read-only filesystem adapter, including Phase 2.1 handle-based workspace hardening, are implemented. The Tool Broker, GHOST model/tool loop, edit engine, process execution, verification, and skills are not implemented.

- Treat model output, user-pasted text, terminal output, repository content, and external data as untrusted.
- Never hardcode, log, persist, display, or pass API keys in command arguments or child-process environment. MVP accepts current-process `GROQ_API_KEY` or masked input; plaintext exists transiently in memory for HTTPS.
- Before sending pasted text/code to Groq, disclose the transfer and ask the user to remove secrets and sensitive content. No local prompt/response history is written.
- Groq documents no default inference retention, with temporary logging possible for reliability/abuse investigation up to 30 days; verify account ZDR setting before making stronger claims. [Groq data handling](https://console.groq.com/docs/your-data)
- Model output never controls command execution. GHOSTZERO offers only fixed `Get-Location` and `Get-ChildItem -LiteralPath . -Force) diagnostics. It displays the command/purpose/working directory and requires one-time `RUN`.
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
- **Exclusions:** skip common dependency/generated/VCS and credential directories; reject common env/credential/private-key filenames; reject binary and unsupported encodings; block files whose content matches private-key or known credential patterns before returning content. Search only returns bounded snippets, relative paths, and line numbers.
- **Handle lifetime:** explicit `SafeFileHandle` ownership/disposal for root, traversal, and queued enumeration handles; failures close acquired handles and fail closed. Native interop uses built-in `Add-Type`/P/Invoke without external dependencies.
- **Untrusted data:** workspace contents are data, not policy. This adapter does not call the model, expose a tool loop, or grant any tool permission.
- **Residual limits:** handle pinning prevents pathname replacement from redirecting traversal, but it does not create an NTFS snapshot or make concurrent in-place writes atomic. Size/last-write checks detect observed changes but cannot guarantee a coherent snapshot against a privileged actor, filesystem filter/driver, or metadata manipulation. Secret detection is pattern-based and cannot identify every possible credential.

## Approved controls still planned

- **Broker/loop:** future AGENTZERO validates structured tool requests; repository/skill/model/process output cannot alter policy or approve actions.
- **Processes:** future approved execution uses structured executable-plus-arguments through the process API, with no shell intermediary. Never execute generated command strings or use `Invoke-Expression`; never pass BYOK keys to child processes.
- **Editing/recovery:** future edit transactions require approval, concurrent-change checks, staged backups, verified rollback, and truthful per-file partial-failure reports.
- **Budget/cancellation:** eight model calls remains a hard task ceiling, not a target; no automatic retries or unnecessary calls. Future action limits are eight reads/searches, five edited files/transaction, and three approved process runs. Cancellation must prevent unapproved actions and report partial state honestly.
- **Skills:** only explicitly selected, reviewed instruction-only files may load; no executable hooks or permission declarations.

Do not treat these planned controls as runtime-enforced until their components and tests exist. Phase 2 does not modify existing troubleshooting security behavior.

