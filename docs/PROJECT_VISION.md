# Project Vision

**Status:** The terminal-first coding-agent architecture is approved. The current implementation remains the troubleshooting MVP plus Agent Orchestration Prototype; coding-agent capabilities are planned and not implemented.

## Positioning
“The Control Plane for Autonomous Development.”

## Vision
GHOSTZERO is “The Control Plane for Autonomous Development”: a terminal-first coding environment that can understand a selected project, make reviewed code changes, and verify them through explicitly approved tools. GHOST is the user-facing coding agent; AGENTZERO is the deterministic policy and task-state controller.

## Approved architecture
GHOST, AGENTZERO, a bounded Filesystem Adapter, Tool Broker, diff-based Edit Engine, approved Verification Engine, and local reviewed instruction-only Skills form the approved target. Specialist Agents for independent engineering work are a later extension, after the single-agent workflow works. The current troubleshooting specialists and Fix Engineer remain implemented historical/current functionality, but are not the future coding agent's initial runtime.

The approved CLI architecture remains lightweight: PowerShell 5.1, Groq/BYOK, built-in facilities, no database, Docker, infrastructure, or Rust migration. Desktop applications, persistent audit history, Git-aware automation, and multi-agent coding delegation are not part of the initial coding-agent implementation.

## Product principles
Control, least privilege, explicit approval, recoverability, and truthful reporting are central. Repository, model, skill, and terminal content is untrusted. No model output may bypass AGENTZERO and the Tool Broker. Eight model calls is a hard ceiling per task, not a target; no automatic retries or unnecessary agent calls.

## Status vocabulary
- **Implemented:** PowerShell troubleshooting MVP and Agent Orchestration Prototype.
- **Approved:** target coding-agent architecture and security requirements.
- **Planned:** filesystem access, agent tool loop, edits, verification, and skills.
- **Unverified:** live Groq behavior and interactive Ctrl+C delivery/cleanup.

