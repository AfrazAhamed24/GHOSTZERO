# Release Checklist

Release preparation status is not a release approval. Check items off only after the release owner verifies them for the actual release candidate.

## Documentation and product scope

- [x] README distinguishes the primary GHOST Skill from the optional standalone runtime.
- [x] Codex installation, invocation, examples, delegation fallback, and limitations are documented.
- [x] Dedicated repository-level Codex installation guide exists at `docs/INSTALLATION.md`.
- [x] Other hosts are described as potential integrations, not supported integrations.
- [x] Phase 7.2 benchmark and Phase 7.2R runner are clearly marked incomplete/experimental; no benchmark claims are made.
- [x] Changelog lists implemented capabilities without assigning a release version.

## Installation and compatibility

- [x] Repository Skill path is documented as `.agents/skills/ghost/SKILL.md`.
- [x] Prior repository-level discovery/invocation evidence is recorded for Codex CLI 0.169.0; it was not rerun during this release preparation.
- [x] Copied only the Skill directory into an isolated temporary workspace and confirmed one copied file matched its source hash; the workspace was removed.
- [ ] Invoke `$ghost` in that external workspace and verify discovery and instruction-following. Not run because this requires a live model/API call, which was prohibited.
- [ ] Validate the released workflow on the Codex version and Windows PowerShell 5.1 environments being advertised.
- [x] Do not advertise GitHub Copilot, Claude Code, OpenCode, or native parallel execution without separate evidence.

## Security and verification

- [x] Document host-agent trust boundaries, standalone workspace restrictions, approval gates, BYOK handling, recovery limits, and known check-to-rename race.
- [x] State that the standalone runtime does not provide process/build/test execution.
- [x] Pattern-scanned current text files; the three credential-shaped matches were inspected and confirmed as synthetic test fixtures. Pattern scanning cannot guarantee absence of all secrets.
- [ ] Inspect the final packaged release artifact for credentials or private data; no package has been produced.
- [ ] Review the release candidate's supported environment and security disclosures.
- [x] Do not run the experimental Phase 7.2 benchmark recovery runner.

## Repository and release readiness

- [ ] Inspect repository cleanliness and ensure no temporary benchmark artifacts are included. Git operations were not performed during this preparation, so cleanliness is unverified.
- [ ] Review release notes and approve the release scope.
- [ ] Approve and assign a version; no version is assigned yet.
- [ ] Select and add a license before public distribution; no `LICENSE` file is present.

## Version recommendation

Recommend **0.1.0** as a candidate initial public version, subject to owner approval and completion of the unchecked release gates. This pre-1.0 recommendation reflects the single documented host workflow, incomplete benchmark, and unverified native parallel delegation; it is not an assigned release version.
