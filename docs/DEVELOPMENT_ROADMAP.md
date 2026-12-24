# Development Roadmap

**Product direction:** GHOSTZERO's primary product is a portable intelligent orchestration Skill for existing AI coding agents. The PowerShell 5.1 runtime and Phases 1–4 remain an optional standalone reference and development/test environment.

## Implemented foundation

- **Phases 1–4 — IMPLEMENTED:** Troubleshooting MVP and Agent Orchestration Prototype; Phase 2.1 handle-based filesystem security; Phase 3 GHOST model/tool loop; Phase 4 approval-gated edit transactions. Preserve these as the compatibility and regression baseline.
- **Unverified behavior:** Live Groq tool-calling/provider behavior and interactive Ctrl+C delivery/cleanup remain unverified. Phase 4 retains its documented narrow same-user check-to-rename race.

## Planned and deferred milestones

### Phase 5 — optional verification infrastructure (DEFERRED)

The original structured, approval-gated process execution and verification design is not discarded, but implementation is deferred until a concrete standalone or integration need exists. Use host-native execution and verification in Skill integrations; do not duplicate host capabilities. If GHOSTZERO owns execution, preserve structured executable/argument validation, explicit per-invocation approval, execution/output/time limits, cancellation, secret/environment isolation, and truthful results. This phase has not started.

### Phase 6.1 — initial Codex Skill (IMPLEMENTED; delegation proof incomplete)

- Repository-level Skill: `.agents/skills/ghost/SKILL.md`, with portable orchestration guidance and a capability snapshot contract.
- Codex CLI 0.169.0 discovered and explicitly invoked the Skill. A trivial task skipped delegation; a dependent parser/caller scenario used sequential Planner, Analyst, Reviewer, and Integrator passes in one primary agent.
- A native two-specialist review was attempted after Codex reported `multi_agent_v2` enabled, but agent creation failed with `invalid thread-store request: no rollout found`. No results were collected and parallel execution was not demonstrated.
- The capability adapter is currently a logical contract in the Skill, not a separate executable adapter. Codex is the only integration target so far.

### Phase 6 — FROZEN

The initial Codex Skill is the only integration in scope for this release. Do not resume host-adapter or distribution work as part of release preparation. Other integrations require separate approval; native parallel delegation remains unverified.

### Phase 7.1 — Skill orchestration workflow (IMPLEMENTED)

The existing Codex Skill implements task assessment, dependency-aware planning, delegation decisions, bounded non-overlapping handoffs, context minimization, capability-aware execution choice, result reconciliation, and verification honesty. Phase 6 remains frozen; native parallel delegation is unverified.

### Phase 7.2 — comparative benchmark (INCOMPLETE)

The five-task A/B benchmark has no valid completed results. Do not claim workflow-quality, token, or efficiency improvements.

### Phase 7.2R — benchmark recovery runner (EXPERIMENTAL / UNSAFE)

Synthetic recovery checks were reported as passing, but the integration investigation found that the runner source fails parsing in PowerShell 7.7.1 and lacks reliable Codex process cancellation. A harmless live command event was observed but execution failed with access denied in the isolated temporary workspace. The runner is not approved for routine execution.

### Remaining Phase 7 work (PLANNED)

Any further orchestration changes require separate approval and concrete host evidence. Continue to account for coordination overhead and context/token costs; more agents are not inherently better. Do not claim parallel execution without observed independent workers and collected results.

## Future distribution and open decisions

The portable contract and initial Codex Skill exist. Native Codex delegation remains unverified; do not advertise it as supported. Phase 6 is frozen. Any future host integration requires separate approval. Open decisions include distribution beyond repository-level Codex Skills, concrete host capability APIs, optional state persistence/ownership, and comparable budget estimation across hosts. These are not release tasks and remain separate from the optional standalone PowerShell runtime.

## Constraints

Preserve Phases 1–4, Groq/BYOK troubleshooting behavior, PowerShell 5.1 standalone availability, and the 3 GB GHOSTZERO project/dependency footprint ceiling. No mandatory database, Docker, local LLM, GUI, or Rust migration. Do not implement Phases 5–7 without their respective approval; Phase 5 remains deferred by default.
