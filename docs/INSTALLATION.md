# Install the GHOST Skill for Codex

This guide covers the repository-level Codex workflow only. It does not document or imply user-level installation or compatibility with other hosts.

## Requirements and scope

- An installed Codex CLI that supports repository-level Skills.
- A GHOSTZERO checkout or release source containing `.agents/skills/ghost/SKILL.md`.
- A target repository where the Skill should be available.

The Skill is instruction-only. It does not need the GHOSTZERO PowerShell runtime, a Groq API key, or package installation. Codex uses its own configured host/model access.

Repository-level Skill discovery and invocation were previously recorded inside the GHOSTZERO repository with Codex CLI 0.169.0. A clean external-workspace copy was structurally checked, but discovery and invocation in that workspace remain unverified. Do not treat this guide as cross-version compatibility evidence.

## Copy into a repository

Run these commands in Windows PowerShell, replacing the example paths. Copy the `ghost` Skill directory only; do not copy the GHOSTZERO source tree or unrelated documents.
Run the copy and verification blocks in the same PowerShell session so the path variables remain defined.

```powershell
$GhostZeroRoot = 'C:\path\to\GHOSTZERO'
$TargetRepo = 'C:\path\to\your-project'
$SourceSkill = Join-Path $GhostZeroRoot '.agents\skills\ghost'
$SkillsRoot = Join-Path $TargetRepo '.agents\skills'
$InstalledSkill = Join-Path $SkillsRoot 'ghost'

if (-not (Test-Path -LiteralPath (Join-Path $SourceSkill 'SKILL.md') -PathType Leaf)) {
    throw 'The source GHOST Skill was not found.'
}
if (Test-Path -LiteralPath $InstalledSkill) {
    throw 'The target already has a ghost Skill directory; inspect it before replacing anything.'
}

New-Item -ItemType Directory -Path $SkillsRoot -Force | Out-Null
Copy-Item -LiteralPath $SourceSkill -Destination $SkillsRoot -Recurse
```

The installed entrypoint must be:

```text
<target-repository>\.agents\skills\ghost\SKILL.md
```

## Verify the copy

Check that the file exists and compare its SHA-256 with the source:

```powershell
$SourceFile = Join-Path $SourceSkill 'SKILL.md'
$InstalledFile = Join-Path $InstalledSkill 'SKILL.md'

if (-not (Test-Path -LiteralPath $InstalledFile -PathType Leaf)) {
    throw 'The installed SKILL.md is missing.'
}

$SourceHash = (Get-FileHash -LiteralPath $SourceFile -Algorithm SHA256).Hash
$InstalledHash = (Get-FileHash -LiteralPath $InstalledFile -Algorithm SHA256).Hash
if ($SourceHash -ne $InstalledHash) {
    throw 'The installed Skill does not match the source.'
}
$InstalledHash
```

The `ghost` directory currently contains only `SKILL.md`. Copying the directory, rather than a single file, preserves the intended layout if reviewed supporting references are added later.

## Discover and invoke

Start a new Codex session from the target repository root, then explicitly invoke the Skill at the Codex prompt:

```powershell
Set-Location -LiteralPath $TargetRepo
codex
```

```text
$ghost Explain how you would approach adding input validation to this project. Do not modify files or delegate.
```

For a simple task, expected guidance is direct work by the primary agent, not unnecessary delegation. A response alone is not proof of successful external Skill discovery unless the host actually loaded the repository Skill.

## If `$ghost` is not discovered

1. Confirm the workspace root is the target repository, not its parent directory.
2. Confirm the path is exactly `.agents/skills/ghost/SKILL.md`.
3. Check that the file begins with the Skill metadata `name: ghost` and a non-empty `description`.
4. Start a new Codex session after installation.
5. Confirm the installed Codex CLI version supports repository-level Skills. The only recorded validation version for this project is 0.169.0; other versions are not claimed as tested.

The Codex Skill list/status UI may vary by CLI version; this project does not claim a specific discovery command beyond explicit `$ghost` invocation.

## Remove the Skill

Review the installed directory first. If it contains only the GHOST Skill and no local additions, remove its entrypoint and then the now-empty directory:

```powershell
$InstalledSkill = Join-Path $TargetRepo '.agents\skills\ghost'
Remove-Item -LiteralPath (Join-Path $InstalledSkill 'SKILL.md')
Remove-Item -LiteralPath $InstalledSkill
```

Do not use the removal commands if the directory contains user-created files. The `.agents\skills` parent directory is left intact.

## User-level and other-host installation

No user-level Codex Skill path has been verified for this project. GitHub Copilot, Claude Code, OpenCode, and other hosts are potential integrations only; no installation instructions are provided for them.
