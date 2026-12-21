# Project Vision

**Status:** The terminal-first coding-agent architecture is approved. The current implementation includes the troubleshooting MVP, Agent Orchestration Prototype, local read-only Phase 2.1 filesystem adapter, and Phase 3 GHOST read-only model/tool loop; editing/verification capabilities remain planned.

## Positioning
“The Control Plane for Autonomous Development.”

## Vision
GHOSTZERO is “The Control Plane for Autonomous Development”: a terminal-first coding environment that can understand a selected project, make reviewed code changes, and verify them through explicitly approved tools. GHOST is the user-facing coding agent; AGENTZERO is the deterministic policy and task-state controller.

## Approved architecture
GHOST, AGENTZERO, a bounded Filesystem Adapter, Tool Broker, diff-based Edit Engine, approved Verification Engine, and local reviewed instruction-only Skills form the approved target. Specialist Agents for independent engineering work are a later extension, after the single-agent workflow works. The current troubleshooting specialists and Fix Engineer remain implemented historical/current functionality, but are not the future coding agent's initial runtime. Phase 2 adds local bounded workspace inspection only; it does not send files to Groq.

The approved CLI architecture remains lightweight: PowerShell 5.1, Groq/BYOK, built-in facilities, no database, Docker, infrastructure, or Rust migration. The implemented agent is limited to secure read-only project inspection. Desktop applications, persistent audit history, Git-aware automation, and multi-agent coding delegation are not part of the initial coding-agent implementation.

## Product principles
Control, least privilege, explicit approval, recoverability, and truthful reporting are central. Repository, model, skill, and terminal content is untrusted. No model output may bypass AGENTZERO and the Tool Broker. Eight model calls is a hard ceiling per task, not a target; no automatic retries or unnecessary agent calls.

## Status vocabulary
- **Implemented:** PowerShell troubleshooting MVP, Agent Orchestration Prototype, read-only workspace/file inspection, and GHOST's bounded read-only model/tool loop.
- **Approved:** target coding-agent architecture and security requirements.
- **Planned:** edits, approved process execution/verification, skills, and coding-specialist agents.
- **Unverified:** live Groq behavior and interactive Ctrl+C delivery/cleanup.

