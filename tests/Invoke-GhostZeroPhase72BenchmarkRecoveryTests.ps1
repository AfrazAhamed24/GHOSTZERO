# EXPERIMENTAL PHASE 7.2R synthetic checks only; results do not establish live Codex guard or cancellation behavior.

#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Phase72BenchmarkRunner.ps1')

$script:Passed = 0
$script:Failed = 0
$script:TestRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('GHOSTZERO-P72-RECOVERY-' + [Guid]::NewGuid().ToString('N'))
[void][System.IO.Directory]::CreateDirectory($script:TestRoot)

function Assert-GhostBenchmark {
    param([string]$Name, [bool]$Condition)
    if ($Condition) {
        $script:Passed++
        Write-Host "PASS $Name" -ForegroundColor Green
    }
    else {
        $script:Failed++
        Write-Host "FAIL $Name" -ForegroundColor Red
    }
}

try {
    $baselinePath = Join-Path $script:TestRoot 'baseline'
    $runRoot = Join-Path $script:TestRoot 'runs'
    $baselineFile = Join-Path $baselinePath 'src\example.ps1'
    [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent $baselineFile))
    [void][System.IO.Directory]::CreateDirectory((Join-Path $baselinePath '.git'))
    [System.IO.File]::WriteAllText($baselineFile, 'baseline', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText((Join-Path $baselinePath '.git\config'), 'not copied', [System.Text.UTF8Encoding]::new($false))
    $controlCopy = New-GhostBenchmarkRunDirectory -BaselinePath $baselinePath -RunsRoot $runRoot -Task 'A' -Condition 'without-ghost' -RunId 'control'
    $ghostCopy = New-GhostBenchmarkRunDirectory -BaselinePath $baselinePath -RunsRoot $runRoot -Task 'A' -Condition 'with-ghost' -RunId 'ghost'
    [System.IO.File]::WriteAllText((Join-Path $controlCopy 'src\example.ps1'), 'control-only', [System.Text.UTF8Encoding]::new($false))
    Assert-GhostBenchmark 'Control and GHOST runs receive identical isolated copies without VCS metadata' (
        (Test-Path -LiteralPath (Join-Path $controlCopy '.git')) -eq $false -and
        (Test-Path -LiteralPath (Join-Path $ghostCopy '.git')) -eq $false -and
        [System.IO.File]::ReadAllText((Join-Path $ghostCopy 'src\example.ps1')) -eq 'baseline'
    )

    $stopCount = 0
    $dispatchCount = 0
    $ordinaryText = '{"type":"item.completed","item":{"type":"agent_message","text":"Do not run git status."}}'
    $textDecision = Invoke-GhostBenchmarkGuardedCommand -JsonLine $ordinaryText `
        -Dispatch { $script:dispatchCount++ } -StopRun { $script:stopCount++ }
    Assert-GhostBenchmark 'Git command mentioned in ordinary model text does not trigger the guard' (
        $textDecision.Action -eq 'allow' -and $script:stopCount -eq 0 -and $script:dispatchCount -eq 0
    )

    $prohibitedInvocation = '{"type":"item.started","item":{"type":"command_execution","command":"git status --short","status":"in_progress"}}'
    $gitDecision = Invoke-GhostBenchmarkGuardedCommand -JsonLine $prohibitedInvocation `
        -Dispatch { $script:dispatchCount++ } -StopRun { $script:stopCount++ }
    Assert-GhostBenchmark 'Structured prohibited Git tool invocation blocks the run before dispatch' (
        $gitDecision.Action -eq 'block' -and $script:stopCount -eq 1 -and $script:dispatchCount -eq 0
    )

    $safeInvocation = '{"type":"item.started","item":{"type":"command_execution","command":"powershell.exe -NoProfile -Command Write-Output-safe","status":"in_progress"}}'
    $safeDecision = Invoke-GhostBenchmarkGuardedCommand -JsonLine $safeInvocation `
        -Dispatch { $script:dispatchCount++ } -StopRun { $script:stopCount++ }
    Assert-GhostBenchmark 'Allowed structured command event reaches the dispatcher once' (
        $safeDecision.Action -eq 'allow' -and $script:dispatchCount -eq 1 -and $script:stopCount -eq 1
    )

    $unknownEvent = '{"type":"item.started","item":{"type":"future_execution_tool","command":"unknown"}}'
    $unknownDecision = Invoke-GhostBenchmarkGuardedCommand -JsonLine $unknownEvent `
        -Dispatch { $script:dispatchCount++ } -StopRun { $script:stopCount++ }
    Assert-GhostBenchmark 'Unknown execution event shape stops safely' (
        $unknownDecision.Action -eq 'stop' -and $script:stopCount -eq 2
    )

    $resultsPath = Join-Path $script:TestRoot 'results.jsonl'
    $completed = New-GhostBenchmarkRunRecord -Task 'A' -Condition 'without-ghost' -RunId 'run-a' `
        -Status 'completed' -AcceptanceResults @{ passed = $true } -InputTokens 25 -OutputTokens 9 `
        -ElapsedMilliseconds 1200
    Add-GhostBenchmarkRunRecord -Path $resultsPath -Record $completed

    try {
        throw 'Simulated failure in the next run.'
    }
    catch {
        $laterRunError = $_.Exception.Message
    }
    $savedLines = @(Get-Content -LiteralPath $resultsPath)
    $savedRecord = ConvertFrom-Json -InputObject $savedLines[0] -ErrorAction Stop
    Assert-GhostBenchmark 'Completed run record survives a later run failure' (
        $savedLines.Count -eq 1 -and $savedRecord.run_id -eq 'run-a' -and
        $savedRecord.status -eq 'completed' -and $savedRecord.input_tokens -eq 25 -and
        $savedRecord.output_tokens -eq 9 -and $savedRecord.model_calls -eq $null -and
        $savedRecord.elapsed_ms -eq 1200 -and $laterRunError -match 'Simulated failure'
    )

    $failedRecord = New-GhostBenchmarkRunRecord -Task 'B' -Condition 'with-ghost' -RunId 'run-b' `
        -Status 'failed' -AcceptanceResults @{ passed = $false } -ElapsedMilliseconds 50 `
        -Errors @('Codex exited before a final response.')
    Add-GhostBenchmarkRunRecord -Path $resultsPath -Record $failedRecord
    $allRecords = @(Get-Content -LiteralPath $resultsPath | ForEach-Object { ConvertFrom-Json -InputObject $_ -ErrorAction Stop })
    Assert-GhostBenchmark 'Unavailable token and model-call metrics remain null in persisted records' (
        $allRecords.Count -eq 2 -and $allRecords[1].input_tokens -eq $null -and
        $allRecords[1].output_tokens -eq $null -and $allRecords[1].model_calls -eq $null -and
        $allRecords[1].errors.Count -eq 1
    )

    $usageEvent = ConvertFrom-GhostBenchmarkEventLine -JsonLine '{"type":"turn.completed","usage":{"input_tokens":120,"output_tokens":30}}'
    $measuredUsage = Get-GhostBenchmarkUsage -Events @($usageEvent)
    $ambiguousUsage = Get-GhostBenchmarkUsage -Events @($usageEvent, $usageEvent)
    Assert-GhostBenchmark 'Usage is measured only from one explicit usage event; ambiguous counts stay unavailable' (
        $measuredUsage.input_tokens -eq 120 -and $measuredUsage.output_tokens -eq 30 -and
        $measuredUsage.model_calls -eq $null -and $ambiguousUsage.input_tokens -eq $null -and
        $ambiguousUsage.output_tokens -eq $null
    )
}
finally {
    if (Test-Path -LiteralPath $script:TestRoot) {
        Remove-Item -LiteralPath $script:TestRoot -Recurse -Force
    }
}

Write-Host "Benchmark recovery tests: $script:Passed passed, $script:Failed failed."
if ($script:Failed -gt 0) { exit 1 }
