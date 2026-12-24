# Project Vision

**Status:** GHOSTZERO's primary product is a portable intelligent orchestration Skill for existing AI coding agents. Phase 6.1 has an initial repository-level Codex Skill and a capability contract; Phase 6 is frozen. Other hosts are potential future integrations, not supported integrations. The PowerShell 5.1 runtime and Phases 1–4 remain implemented as an optional standalone reference and development/test environment.

## Positioning
“The Control Plane for Autonomous Development.”

## Vision
GHOST improves how a host coding agent approaches engineering work: understand the request and relevant project context, assess complexity and dependencies, decide whether delegation is worthwhile, plan bounded work, reduce context and token use, prevent duplicated effort, and integrate and verify results. The host agent remains responsible for development and uses its native project, editing, command, testing, and delegation capabilities.

The repository-level Codex Skill is the only host integration currently documented as supported. GitHub Copilot, Claude Code, OpenCode, and other agents are potential future integrations; compatibility has not been demonstrated. The PowerShell runtime is optional and standalone. GHOST must not pretend to create parallel agents when the host does not support them or create agents when delegation is not justified.

## Architecture direction
The initial Codex GHOST Skill at `.agents/skills/ghost/SKILL.md` provides the core orchestration guidance and capability snapshot contract. Host-specific adapters will later detect available capabilities and map GHOST's work plans to native host-agent functions. Unsupported or unknown delegation must fall back to a clear sequential workflow rather than simulated agents. Codex discovery and sequential fallback were tested; native delegation was not demonstrated because a Codex agent-creation attempt failed before producing worker results.

AGENTZERO evolves into a lightweight deterministic orchestration component for task/dependency state, applicable policies, context and budget tracking, coordination, and result tracking. It is not mandatory for basic Skill workflows that can be handled directly by the host. Where GHOSTZERO owns a standalone execution environment, AGENTZERO remains responsible for its execution policies.

## Existing implementation
Phases 1–4 remain implemented: the PowerShell 5.1 troubleshooting MVP, Agent Orchestration Prototype, Phase 2.1 handle-based filesystem adapter, Phase 3 GHOST model/tool loop, and Phase 4 approval-gated edit transactions. Preserve these as a reference implementation and regression baseline; standalone GHOSTZERO is optional and is no longer the primary product.

## Planned product milestones
- **Phase 5 — optional verification infrastructure:** defer implementation until a concrete standalone or integration requirement justifies it. Reuse AGENTZERO's policy controls when GHOSTZERO owns execution; do not duplicate host-native execution or verification.
- **Phase 6.1 — initial Codex Skill:** implemented at the repository-level Codex path with a portable capability contract and honest sequential fallback. Explicit discovery/invocation and the sequential examples were verified; native delegation remains unverified.
- **Phase 6 — frozen:** no additional host adapter or distribution work is included in this release. Other hosts are potential future integrations requiring separate approval.
- **Phase 7.1 — orchestration workflow:** implemented in the Codex Skill, including task assessment, delegation decisions, bounded handoffs, capability-aware execution, result integration, and verification honesty.
- **Phase 7.2 — comparative benchmark:** incomplete; no A/B results or workflow-improvement claims are available.
- **Phase 7.2R — benchmark recovery runner:** experimental and unsafe for routine execution. It is not an approved release tool.
- **Remaining Phase 7 work:** planned; native parallel delegation remains unverified.

## Product principles
Control, least privilege, explicit host-native permissions, recoverability where GHOSTZERO owns side effects, and truthful reporting remain central. Treat repository, model, Skill, and process output as untrusted. Avoid unnecessary model calls, agent creation, duplicated work, context, and cost.

## Status vocabulary
- **Implemented:** Phases 1–4 in the optional standalone reference runtime.
- **Implemented:** Initial Phase 6.1 Codex Skill and capability contract.
- **Frozen:** Phase 6 beyond the initial Codex Skill; other host integrations are outside this release.
- **Planned:** Any remaining Phase 7 work beyond the implemented 7.1 Skill workflow.
- **Deferred:** Phase 5 standalone/integration verification infrastructure, pending a concrete need.
- **Incomplete / experimental:** Phase 7.2 benchmark and Phase 7.2R recovery runner, respectively.
- **Unverified:** Native Codex parallel delegation and compatibility with other hosts.
- **Unverified:** live Groq behavior and interactive Ctrl+C delivery/cleanup in the standalone runtime.
