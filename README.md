# GHOSTZERO

**Lightweight Intelligent Orchestration for AI Coding Agents.**

> The intelligence behind your AI agents.

```text
                 .-""""""""-.
              .-'            '-.
            .'    G H O S T     '.
           /                      \
          |     PLAN -> ROUTE      |
          |   INTEGRATE -> VERIFY |
           \                      /
            '._                _.'
               '-----.  .-----'
                     |  |
                  HOST AGENT
```

**GHOST** means **Generative Hierarchy for Orchestrating Specialized Tasks**. It helps existing coding agents decide when to delegate, how to coordinate bounded specialist work, and when to keep execution simple.

[![Status: pre-release](https://img.shields.io/badge/status-pre--release-6e7781?style=flat-square)](#status-and-roadmap)
[![Workflow: Codex repository Skill](https://img.shields.io/badge/workflow-Codex%20repository%20Skill-238636?style=flat-square)](#installation)

The host agent remains responsible for implementation, tools, permissions, native delegation, and verification. GHOST is not a coding model, a replacement agent, or a guarantee of parallel execution. The portable GHOST Skill is the primary product; the PowerShell runtime is an optional reference.

| [Overview](#overview) | [Why GHOST](#the-orchestration-problem) | [Architecture](#architecture) |
|---|---|---|
| [Workflow](#workflow) | [Comparison](#comparison) | [Installation](#installation) |
| [Usage](#usage-examples) | [Security](#security-and-trust-boundaries) | [Roadmap](#status-and-roadmap) |

## Overview

AI coding agents already know how to write, debug, refactor, and test code. The harder workflow question is often **how to organize the work**: whether to delegate, which perspectives are useful, how dependencies affect order, and how to integrate results without repeating analysis.

GHOST provides orchestration guidance inside the host agent. It assesses the task, chooses direct work or a bounded workflow, checks the host's actual capabilities, and coordinates result integration. The host owns all side effects and permissions.

The only documented host workflow is the repository-level Codex Skill at [`.agents/skills/ghost/SKILL.md`](.agents/skills/ghost/SKILL.md). Its repository discovery and invocation were previously recorded with Codex CLI 0.169.0. Clean external-workspace discovery and invocation remain unverified. Other hosts are possible future integrations, not supported integrations in this release.

## The orchestration problem

More agents do not automatically mean better engineering. Delegation can add model calls and context, increase latency, duplicate investigation, and create integration work. Dependent changes also need prerequisite-aware ordering. Parallelism is only real when the host actually starts independent workers and collects their results.

| Without an orchestration layer | With GHOST guidance |
|---|---|
| Delegation may happen before task scope is clear | Assess complexity, dependencies, and ownership first |
| Roles can overlap or leave gaps | Bound responsibilities and define deliverables |
| Repeated context and inspection can accumulate | Pass only relevant evidence and avoid duplicate work |
| Dependent tasks can be scheduled out of order | Keep dependencies explicit and work in prerequisite order |
| Tool availability may be assumed | Require evidence of relevant host capabilities |
| Results may be accepted without reconciliation | Identify missing or conflicting findings before integration |

GHOST is designed to improve these decisions, not to eliminate mistakes or guarantee better task outcomes.

## Architecture

The boxes inside the GHOST Skill are **logical responsibilities in one workflow**, not six independent agents. AGENTZERO is optional; the portable Skill does not require a separate runtime.

```mermaid
flowchart TD
    U["User request"] --> H["Host coding agent"]

    subgraph G["GHOST Skill: one orchestration workflow"]
        direction TB
        TI["Task Intelligence"] --> DD["Delegation Decision"]
        DD --> SS["Specialist Selection"]
        SS --> CT["Context and Token Optimization"]
        CT --> CA["Capability Assessment"]
        CA --> EP["Execution Planning"]
    end

    H --> TI
    EP --> ES["Direct, sequential, or verified parallel"]
    ES --> HX["Host-native coding, tools, and delegation"]
    HX --> RI["Result Integration"]
    RI --> HV["Host-native verification"]
    HV --> FR["Final response: observed outcomes and gaps"]

    AZ["AGENTZERO (optional)"] -. optional deterministic state or policy support .-> TI
    H -. retains permission and approval control .-> HX
```

GHOST does not implement host tools, grant permissions, create workers by itself, or perform verification. It guides the host agent in using capabilities that are actually available.

## Workflow

```mermaid
flowchart TD
    R["1. Understand outcome, acceptance criteria, and constraints"] --> C["2. Assess complexity and dependencies"]
    C --> S{"Simple and self-contained?"}

    S -- "Yes" --> A["A. Direct work by the primary agent"]
    S -- "No" --> M{"Moderate or tightly coupled?"}
    M -- "Yes" --> B["B. One owner; plan internal steps"]
    M -- "No" --> I{"3. Independent, bounded workstreams?"}

    I -- "No; dependencies dominate" --> D["Order dependent steps; use sequential work"]
    I -- "Yes" --> O["4. Compare expected benefit with coordination overhead"]
    O --> W{"Delegation is worthwhile?"}
    W -- "No" --> D
    W -- "Yes" --> K{"5. Creation, parallel execution, and result collection verified?"}
    K -- "No or unknown" --> D
    K -- "Yes, within host restrictions" --> P["C. Delegate independent tasks through host-native tools"]

    A --> X["6. Host performs authorized work"]
    B --> X
    D --> X
    P --> X
    X --> RC["7. Collect available results"]
    RC --> Q["8. Reconcile missing or conflicting evidence"]
    Q --> V["9. Coordinate host-native verification"]
    V --> F["10. Report observed outcomes and remaining gaps"]
```

For complex **dependent** work, order the steps and use the primary agent's sequential workflow. Sequential role perspectives are analysis passes by that same agent, not independent workers. Parallel delegation is appropriate only for bounded independent work when the host supports it and the benefit justifies the handoff and integration cost.

## Comparison

| Capability | Basic single-agent workflow | Uncoordinated multi-agent workflow | GHOST-assisted workflow |
|---|---|---|---|
| Task decomposition | Often informal | May divide work before mapping dependencies | Assesses scope and dependencies before selecting a strategy |
| Delegation decision | Usually stays with one agent; criteria may be implicit | Can over-delegate or under-delegate | Delegates only when expected benefit exceeds overhead |
| Dependency awareness | Depends on the agent's planning | Work may proceed in the wrong order | Keeps prerequisites explicit; dependent steps stay ordered |
| Specialist selection | One generalist perspective | Roles may be redundant | Selects only roles useful to the task |
| Responsibility boundaries | One owner, but scope can remain implicit | Overlap can duplicate inspections and edits | Bounded, non-overlapping handoffs with expected deliverables |
| Context duplication | Usually one context | Each worker may repeat setup and inspection | Encourages minimal, task-specific handoff context |
| Parallel execution evidence | Not applicable unless agents are used | Parallelism may be assumed from a plan | Requires observable worker execution and collected results |
| Result integration | Main agent integrates its own work | Contradictions or gaps can be missed | Reconciles findings and distinguishes evidence from assumptions |
| Verification ownership | Host agent | Host agent, sometimes unclear in the plan | Host agent retains verification; GHOST coordinates it |

These are workflow characteristics, not benchmark results. GHOST does not guarantee that its recommendations will improve task quality, latency, or token use.

### GHOST and a standalone coding agent

| | GHOST Skill | Standalone coding agent |
|---|---|---|
| Primary role | Orchestration guidance for an existing host | Performs coding tasks using its own model and tools |
| Code changes | Host agent makes and approves changes | Depends on that agent's implementation and permission model |
| Tool execution | Uses host-native tools under host policy | Uses the standalone product's own tools and controls |
| Relationship | Complements the host; does not replace it | Owns its coding workflow |
| GHOSTZERO reference runtime | Separate optional PowerShell implementation; not the Skill's execution backend | Not the primary GHOSTZERO product |

## Installation

The supported documented workflow is a **repository-level Codex Skill**. Installation steps and the current verification boundary are in [`docs/INSTALLATION.md`](docs/INSTALLATION.md).

The Skill requires no GHOSTZERO runtime, Groq key, or package installation. User-level installation and integrations for GitHub Copilot, Claude Code, OpenCode, or other hosts are not documented as supported.

## Usage examples

These examples illustrate the Skill's intended reasoning; they are not benchmark results.

<details>
<summary><strong>1. Simple task — add input validation</strong></summary>

**Request:** `Add input validation to this function.`

**GHOST strategy:** Treat this as a small, bounded change. Identify the expected valid input and existing error-handling convention, then keep ownership with the primary agent.

**Expected plan:** Implement directly; verify against the relevant existing tests if the host can do so.

**Does not claim:** That another agent is needed, that files were changed, or that verification passed before the host reports actual results.

</details>

<details>
<summary><strong>2. Moderate task — refactor a parser and update tests</strong></summary>

**Request:** `Refactor this parser and update its existing tests.`

**GHOST strategy:** Map parser callers, shared behavior, and test expectations. Keep coupled edits under one owner when parallel handoffs would create overlap.

**Expected plan:** Inspect the dependency chain once, make the coordinated change, then run the relevant host-native tests if authorized.

**Does not claim:** That separate roles or agents ran merely because multiple perspectives were considered.

</details>

<details>
<summary><strong>3. Complex task — authentication, database performance, and API reliability</strong></summary>

**Request:** `Investigate authentication, database performance, and API reliability.`

**GHOST strategy:** Clarify acceptance criteria; identify evidence, shared components, and dependencies; determine whether the three areas are genuinely separable; weigh coordination and context costs.

**Expected plan:** Define specialist scopes only for useful independent workstreams. Use parallel delegation only if the host exposes and successfully uses independent workers, parallel execution, and result collection. Otherwise order dependencies and work sequentially.

**Does not claim:** That complexity alone justifies delegation, or that parallelism occurred without host evidence.

</details>

<details>
<summary><strong>4. Unsupported or unknown delegation</strong></summary>

**Request:** `Review this multi-step change, but the host does not expose reliable sub-agent support.`

**GHOST strategy:** Treat the missing capability as unavailable for decisions that depend on it.

**Expected plan:** Keep one primary owner and use only useful sequential role perspectives, carrying forward concise evidence.

**Does not claim:** Independent agents, parallel work, or an external review.

</details>

## Security and trust boundaries

### The GHOST Skill

- The host controls project access, file edits, command execution, permissions, approvals, native delegation, and verification.
- GHOST guidance cannot override host policy or grant capabilities.
- Treat repository content and worker/tool output as untrusted evidence. Reconcile results rather than accepting them blindly.
- Keep handoffs minimal and bounded. If capability evidence is unknown, prefer direct or sequential work.
- The Skill is not a secret scanner and does not guarantee detection of credentials.

### Optional standalone PowerShell reference

The standalone runtime is separate from the Skill. It is limited to fixed local NTFS workspaces, relative-path operations, bounded inspection, and approved text-file replacements. It rejects traversal, reparse points, and multiply hard-linked files; unsupported volumes fail closed. Edits display the complete diff and require exact `APPLY` approval. GHOST mode requires exact `SEND` approval before task data and selected tool results are sent to Groq.

Its recovery store is local and ACL-protected, but does not defend against privileged or same-user tampering. Windows does not provide an atomic compare-and-swap for the final file identity/hash check and rename; a narrow concurrent same-user replacement race remains. Secret detection is pattern-based and incomplete. The runtime does not execute processes, builds, tests, dependency installation, Git, or host sub-agents.

BYOK applies only to the standalone runtime: use the current-process `GROQ_API_KEY` or the masked prompt, never a command-line argument, source file, prompt, log, or child-process environment. The Codex Skill itself does not call Groq or require an API key. See the [Security Policy](docs/SECURITY_POLICY.md).

## Status and roadmap

| Phase | Status | Release note |
|---|---|---|
| 1–4 | Completed according to recorded validation | Optional PowerShell 5.1 reference runtime |
| 5 | Deferred | No standalone process/verification infrastructure |
| 6 | Implemented and frozen | Initial Codex repository Skill only; no other host adapter |
| 7.1 | Implemented and approved | Orchestration decision workflow in the Skill |
| 7.2 | Incomplete | Comparative benchmark has no valid completed results |
| 7.2R | Experimental; unsafe for routine use | Recovery runner is not approved for benchmark execution |

Native parallel delegation has not been verified. Benchmark improvements have not been established. Clean external-workspace discovery and invocation remain unverified. Codex is the only documented host workflow. The project is **not described as production-ready**; version `0.1.0` has not been assigned or approved. No `LICENSE` file is currently present, so licensing terms are not declared.

For details, see [Current Status](docs/CURRENT_STATUS.md), [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md), [Testing Strategy](docs/TESTING_STRATEGY.md), and [Changelog](CHANGELOG.md).

## Closing

> More agents don't automatically mean better engineering.  
> Better orchestration does.

**GHOSTZERO**  
The intelligence behind your AI agents.

---

**Documentation:** [Installation](docs/INSTALLATION.md) · [Vision](docs/PROJECT_VISION.md) · [Requirements](docs/PRODUCT_REQUIREMENTS.md) · [Architecture](docs/SYSTEM_ARCHITECTURE.md) · [Status](docs/CURRENT_STATUS.md) · [Roadmap](docs/DEVELOPMENT_ROADMAP.md) · [Security](docs/SECURITY_POLICY.md) · [Testing](docs/TESTING_STRATEGY.md) · [Release checklist](docs/RELEASE_CHECKLIST.md)
