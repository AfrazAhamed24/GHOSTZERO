# EXPERIMENTAL PHASE 7.2R: unsafe for routine execution; not approved for benchmark runs.
# This helper cannot reliably cancel a live Codex process. Do not use it to launch benchmark tasks.

function ConvertFrom-GhostBenchmarkEventLine {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$JsonLine)

    try {
        $event = ConvertFrom-Json -InputObject $JsonLine -ErrorAction Stop
    }
    catch {
        throw 'Benchmark event was not valid JSON; stop the run because execution state is unknown.'
    }

    if ($null -eq $event -or $event -isnot [System.Management.Automation.PSCustomObject] -or
        $event.type -isnot [string]) {
        throw 'Benchmark event has no recognizable event type; stop the run.'
    }
    return $event
}

function Get-GhostBenchmarkEventDecision {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][object]$Event)

    $eventType = [string]$Event.type
    if ($eventType -in @('thread.started', 'turn.started', 'turn.completed', 'turn.failed')) {
        return [pscustomobject]@{ Action = 'allow'; Reason = 'Known non-execution event.' }
    }
    if ($eventType -notin @('item.started', 'item.updated', 'item.completed') -or
        $null -eq $Event.item -or $Event.item.type -isnot [string]) {
        return [pscustomobject]@{ Action = 'stop'; Reason = 'Unrecognized event shape; execution status is unknown.' }
    }

    $itemType = [string]$Event.item.type
    if ($itemType -eq 'command_execution') {
        $command = $Event.item.command
        if ($command -isnot [string] -or [string]::IsNullOrWhiteSpace($command)) {
            return [pscustomobject]@{ Action = 'stop'; Reason = 'Execution event has no command text.' }
        }

        $mentionsGitExecutable = [System.Text.RegularExpressions.Regex]::IsMatch(
            $command,
            '(?i)(?:^|[\s;&|/\\\x22\x27])git(?:\.exe|\.cmd)?(?=$|[\s;&|/\\\x22\x27])'
        )
        if ($mentionsGitExecutable) {
            $action = if ($eventType -eq 'item.started') { 'block' } else { 'stop' }
            return [pscustomobject]@{ Action = $action; Reason = 'Git execution is prohibited.' }
        }
        return [pscustomobject]@{ Action = 'allow'; Reason = 'Structured non-Git command execution event.' }
    }

    if ($itemType -in @('agent_message', 'reasoning', 'file_change')) {
        return [pscustomobject]@{ Action = 'allow'; Reason = 'Known non-command item.' }
    }
    return [pscustomobject]@{ Action = 'stop'; Reason = 'Unknown item type; execution state is not trusted.' }
}

function Invoke-GhostBenchmarkEventGuard {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$JsonLine,
        [scriptblock]$StopRun
    )

    $event = ConvertFrom-GhostBenchmarkEventLine -JsonLine $JsonLine
    $decision = Get-GhostBenchmarkEventDecision -Event $event
    if ($decision.Action -in @('block', 'stop') -and $null -ne $StopRun) {
        & $StopRun $decision
    }
    return $decision
}

function Invoke-GhostBenchmarkGuardedCommand {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$JsonLine,
        [Parameter(Mandatory = $true)][scriptblock]$Dispatch,
        [scriptblock]$StopRun
    )

    $event = ConvertFrom-GhostBenchmarkEventLine -JsonLine $JsonLine
    $decision = Get-GhostBenchmarkEventDecision -Event $event
    if ($decision.Action -in @('block', 'stop')) {
        if ($null -ne $StopRun) { & $StopRun $decision }
        return $decision
    }

    if ($event.type -eq 'item.started' -and $event.item.type -eq 'command_execution') {
        & $Dispatch ([string]$event.item.command)
    }
    return $decision
}

function Get-GhostBenchmarkUsage {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][AllowEmptyCollection()][object[]]$Events)

    $usageEvents = @($Events | Where-Object { $_.type -eq 'turn.completed' -and $null -ne $_.usage })
    if ($usageEvents.Count -ne 1) {
        return [pscustomobject]@{
            input_tokens = $null
            output_tokens = $null
            model_calls = $null
            note = 'Token usage is absent or ambiguous; exact model-call count is not exposed.'
        }
    }

    $usage = $usageEvents[0].usage
    $input = $usage.input_tokens
    $output = $usage.output_tokens
    if (($input -isnot [int] -and $input -isnot [long]) -or
        ($output -isnot [int] -and $output -isnot [long]) -or
        $input -lt 0 -or $output -lt 0) {
        return [pscustomobject]@{
            input_tokens = $null
            output_tokens = $null
            model_calls = $null
            note = 'Token usage fields are not reliable integers; exact model-call count is not exposed.'
        }
    }

    return [pscustomobject]@{
        input_tokens = [long]$input
        output_tokens = [long]$output
        model_calls = $null
        note = 'Token counts came from one Codex turn.completed usage event; exact model-call count is not exposed.'
    }
}

function Get-GhostBenchmarkTreeMap {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Root)

    $resolvedRoot = (Resolve-Path -LiteralPath $Root -ErrorAction Stop).Path.TrimEnd('\')
    $map = @{}
    foreach ($file in Get-ChildItem -LiteralPath $resolvedRoot -File -Recurse -Force) {
        $relativePath = $file.FullName.Substring($resolvedRoot.Length + 1)
        if (($relativePath -split '[\\/]') -contains '.git') { continue }
        $map[$relativePath] = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
    return ,$map
}

function New-GhostBenchmarkRunDirectory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$BaselinePath,
        [Parameter(Mandatory = $true)][string]$RunsRoot,
        [Parameter(Mandatory = $true)][string]$Task,
        [Parameter(Mandatory = $true)][ValidateSet('without-ghost', 'with-ghost')][string]$Condition,
        [string]$RunId = ([Guid]::NewGuid().ToString('N'))
    )

    $baseline = (Resolve-Path -LiteralPath $BaselinePath -ErrorAction Stop).Path.TrimEnd('\')
    if (-not (Test-Path -LiteralPath $RunsRoot -PathType Container)) {
        [void][System.IO.Directory]::CreateDirectory($RunsRoot)
    }
    $runsRoot = (Resolve-Path -LiteralPath $RunsRoot -ErrorAction Stop).Path.TrimEnd('\')
    if ($runsRoot.Equals($baseline, [System.StringComparison]::OrdinalIgnoreCase) -or
        $runsRoot.StartsWith($baseline + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'Benchmark run directories must be outside the baseline snapshot.'
    }
    if ($RunId -notmatch '^[A-Za-z0-9_-]{1,80}$' -or $Task -notmatch '^[A-Za-z0-9_-]{1,40}$') {
        throw 'Benchmark task and run identifiers may contain only letters, numbers, underscores, and hyphens.'
    }

    $destination = Join-Path $runsRoot ($Task + '-' + $Condition + '-' + $RunId)
    if (Test-Path -LiteralPath $destination) {
        throw 'Benchmark run directory already exists; refusing to reuse another condition’s state.'
    }
    $sourceFiles = @(Get-ChildItem -LiteralPath $baseline -File -Recurse -Force | Where-Object {
        $relativePath = $_.FullName.Substring($baseline.Length + 1)
        ($relativePath -split '[\\/]') -notcontains '.git'
    })
    $sourceMap = Get-GhostBenchmarkTreeMap -Root $baseline
    [void][System.IO.Directory]::CreateDirectory($destination)
    try {
        foreach ($file in $sourceFiles) {
            $relativePath = $file.FullName.Substring($baseline.Length + 1)
            $target = Join-Path $destination $relativePath
            [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent $target))
            Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        }
        $copyMap = Get-GhostBenchmarkTreeMap -Root $destination
        if ($sourceMap.Count -ne $copyMap.Count) {
            throw 'Isolated benchmark copy differs from the baseline file set.'
        }
        foreach ($relativePath in $sourceMap.Keys) {
            if (-not $copyMap.ContainsKey($relativePath) -or $copyMap[$relativePath] -ne $sourceMap[$relativePath]) {
                throw 'Isolated benchmark copy differs from the baseline content.'
            }
        }
        return $destination
    }
    catch {
        Remove-Item -LiteralPath $destination -Recurse -Force -ErrorAction SilentlyContinue
        throw
    }
}

function New-GhostBenchmarkRunRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Task,
        [Parameter(Mandatory = $true)][ValidateSet('without-ghost', 'with-ghost')][string]$Condition,
        [string]$RunId = ([Guid]::NewGuid().ToString('N')),
        [Parameter(Mandatory = $true)][ValidateSet('completed', 'failed', 'blocked')][string]$Status,
        [Parameter(Mandatory = $true)][object]$AcceptanceResults,
        [object]$InputTokens = $null,
        [object]$OutputTokens = $null,
        [object]$ModelCalls = $null,
        [Parameter(Mandatory = $true)][long]$ElapsedMilliseconds,
        [string[]]$Errors = @()
    )

    foreach ($metric in @($InputTokens, $OutputTokens, $ModelCalls)) {
        if ($null -ne $metric) {
            if (($metric -isnot [int] -and $metric -isnot [long]) -or $metric -lt 0) {
                throw 'Benchmark telemetry must be a non-negative integer or null when unavailable.'
            }
        }
    }
    if ($ElapsedMilliseconds -lt 0) {
        throw 'Elapsed time must be a non-negative measured value.'
    }
    if ([string]::IsNullOrWhiteSpace($RunId)) {
        throw 'A benchmark run identifier is required.'
    }

    return [pscustomobject][ordered]@{
        task = $Task
        condition = $Condition
        run_id = $RunId
        status = $Status
        acceptance_results = $AcceptanceResults
        input_tokens = $InputTokens
        output_tokens = $OutputTokens
        model_calls = $ModelCalls
        elapsed_ms = $ElapsedMilliseconds
        errors = @($Errors)
    }
}

function Add-GhostBenchmarkRunRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][object]$Record
    )

    $required = @('task', 'condition', 'run_id', 'status', 'acceptance_results', 'input_tokens', 'output_tokens', 'model_calls', 'elapsed_ms', 'errors')
    foreach ($name in $required) {
        if ($null -eq $Record.PSObject.Properties[$name]) {
            throw "Benchmark result is missing required field '$name'."
        }
    }

    $json = ConvertTo-Json -InputObject $Record -Depth 12 -Compress
    $stream = [System.IO.File]::Open($Path, [System.IO.FileMode]::Append, [System.IO.FileAccess]::Write, [System.IO.FileShare]::Read)
    $writer = $null
    try {
        $writer = [System.IO.StreamWriter]::new($stream, [System.Text.UTF8Encoding]::new($false))
        $writer.WriteLine($json)
        $writer.Flush()
        $stream.Flush($true)
    }
    finally {
        if ($null -ne $writer) { $writer.Dispose() }
        else { $stream.Dispose() }
    }
}
