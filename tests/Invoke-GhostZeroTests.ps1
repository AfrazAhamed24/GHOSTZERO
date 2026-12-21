#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'ghostzero.ps1') -NoStart
$script:OriginalSecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol

$script:Passed = 0
$script:Failed = 0

function Assert-Ghost {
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

function New-GhostTransportCopies {
    param([Parameter(Mandatory = $true)][scriptblock]$Template)
    return @(
        [scriptblock]::Create($Template.ToString()),
        [scriptblock]::Create($Template.ToString()),
        [scriptblock]::Create($Template.ToString())
    )
}

$banner = Get-GhostZeroBanner
Assert-Ghost 'CLI startup identifies provider, model, and BYOK without clutter' ($banner -match 'GHOSTZERO' -and $banner -match 'Groq' -and $banner -match 'openai/gpt-oss-120b' -and $banner -match 'GROQ_API_KEY' -and $banner -match 'masked prompt' -and $banner -notmatch 'ASCII art|press any key')
$inputInstructions = Get-GhostInputInstructions
Assert-Ghost 'input instructions explain optional code, preserved lines, and :done' ($inputInstructions -match 'optional related code' -and $inputInstructions -match 'line breaks' -and $inputInstructions -match ':done')

$parsed = ConvertFrom-GhostInputLines -Lines @('error line', '', 'code line', ':done', 'ignored line')
Assert-Ghost 'multiline input and sentinel' ($parsed -ceq "error line`n`ncode line")
$missingSentinelFailed = $false
try { ConvertFrom-GhostInputLines -Lines @('error line') | Out-Null } catch { $missingSentinelFailed = $true }
Assert-Ghost 'input requires sentinel' $missingSentinelFailed
$emptyInputFailed = $false
try { ConvertFrom-GhostInputLines -Lines @(' ', "`t", ':done') | Out-Null } catch { $emptyInputFailed = $true }
Assert-Ghost 'whitespace-only input is rejected' $emptyInputFailed
$oversizedInputFailed = $false
try { ConvertFrom-GhostInputLines -Lines @(('x' * 50001), ':done') | Out-Null } catch { $oversizedInputFailed = $_.Exception.Message -match '50,000' }
Assert-Ghost 'input over the documented limit is rejected clearly' $oversizedInputFailed

$successTransport = {
    param($Request)
    $script:CapturedUri = $Request.Uri
    $script:CapturedBody = $Request.Body
    $script:CapturedAuth = $Request.Headers.Authorization
    $script:CapturedTls12 = (([System.Net.ServicePointManager]::SecurityProtocol -band [System.Net.SecurityProtocolType]::Tls12) -ne 0)
    return [pscustomobject]@{
        choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Explanation: test analysis.' } })
    }
}
$success = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample error' -Transport $successTransport
Assert-Ghost 'Groq request payload and successful response' ($success.Success -and $success.Text -match 'test analysis' -and $script:CapturedUri -eq 'https://api.groq.com/openai/v1/chat/completions' -and $script:CapturedAuth -eq 'Bearer test-key' -and $script:CapturedBody -match 'openai/gpt-oss-120b')
Assert-Ghost 'Groq request disables streaming' ($script:CapturedBody -match '"stream":false')
Assert-Ghost 'request enables TLS 1.2 and restores process setting' ($script:CapturedTls12 -and [System.Net.ServicePointManager]::SecurityProtocol -eq $script:OriginalSecurityProtocol)
$requestMessages = (ConvertFrom-Json -InputObject $script:CapturedBody).messages
$systemPrompt = $requestMessages[0].content
Assert-Ghost 'analysis prompt requests ordered response sections and language/tool-aware structure' ($systemPrompt -match 'Error explanation; Root cause; Likely causes; Recommended fixes; Optional corrected code or diff' -and $systemPrompt -match 'Python' -and $systemPrompt -match 'JavaScript/Node.js' -and $systemPrompt -match 'PowerShell' -and $systemPrompt -match 'C/C\+\+' -and $systemPrompt -match 'Git' -and $systemPrompt -match 'package/dependency')

$parallelGate = [System.Threading.CountdownEvent]::new(3)
function New-GhostBarrierTransport {
    param([System.Threading.CountdownEvent]$Gate)
    $gateReference = $Gate
    return {
        param($Request)
        $null = $gateReference.Signal()
        if (-not $gateReference.Wait(8000)) { throw 'Specialist requests did not overlap.' }
        $system = (ConvertFrom-Json -InputObject $Request.Body).messages[0].content
        return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = "Evidence`n$system" } }) }
    }.GetNewClosure()
}
$parallelTransports = @((New-GhostBarrierTransport $parallelGate), (New-GhostBarrierTransport $parallelGate), (New-GhostBarrierTransport $parallelGate))
$tlsBeforeWave = [System.Net.ServicePointManager]::SecurityProtocol
$parallelWave = Invoke-GhostAgentWave -ApiKey 'test-only-key' -InputText 'mock error and code' -SpecialistTransports $parallelTransports -WaveTimeoutSeconds 20
Assert-Ghost 'three specialists enter their transports concurrently' ($parallelGate.CurrentCount -eq 0 -and @($parallelWave.Agents | Where-Object { $_.State -eq 'COMPLETED' }).Count -eq 3)
Assert-Ghost 'specialist wave restores process TLS and counts three dispatched requests' ([System.Net.ServicePointManager]::SecurityProtocol -eq $tlsBeforeWave -and @($parallelWave.Agents | Where-Object { $_.Dispatched }).Count -eq 3)
$parallelGate.Dispose()

$normalTransport = {
    param($Request)
    if ($Request.Body -match 'test-only-key') { throw 'credential entered request body' }
    $payload = ConvertFrom-Json -InputObject $Request.Body
    $system = [string]$payload.messages[0].content
    if ($system -match 'You are the Fix Engineer') {
        if ($payload.max_completion_tokens -ne 1200) { throw 'Fix Engineer output ceiling is incorrect.' }
        $context = [string]$payload.messages[1].content
        if ($context -notmatch 'supplied problem and code' -or $context -notmatch 'Code Analyst finding' -or $context -notmatch 'Runtime Expert finding' -or $context -notmatch 'Dependency Agent finding') { throw 'Fix Engineer did not receive all real reports.' }
        return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Consolidated mock troubleshooting report.' } }) }
    }
    if ($payload.max_completion_tokens -ne 600) { throw 'Specialist output ceiling is incorrect.' }
    $role = if ($system -match 'You are the Code Analyst') { 'Code Analyst' } elseif ($system -match 'You are the Runtime Expert') { 'Runtime Expert' } else { 'Dependency Agent' }
    return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = "Evidence`n$role finding from supplied input." } }) }
}
$normalTask = Invoke-GhostZeroOrchestration -ApiKey 'test-only-key' -InputText 'supplied problem and code' -Transport $normalTransport -SpecialistTransports (New-GhostTransportCopies $normalTransport)
Assert-Ghost 'Agent Zero collects all specialists and Fix Engineer synthesis within four requests' ($normalTask.RequestCount -eq 4 -and $normalTask.OrchestratorState -eq 'COMPLETED' -and $normalTask.FinalText -eq 'Consolidated mock troubleshooting report.' -and @($normalTask.Agents | Where-Object { $_.State -eq 'COMPLETED' }).Count -eq 4)

$alreadyCancelled = [System.Threading.CancellationTokenSource]::new()
$alreadyCancelled.Cancel()
$cancelledBeforeDispatch = Invoke-GhostAgentWave -ApiKey 'test-only-key' -InputText 'cancel before dispatch' -SpecialistTransports (New-GhostTransportCopies $normalTransport) -CancellationToken $alreadyCancelled.Token
Assert-Ghost 'pre-cancelled task skips all specialists without dispatch' ($cancelledBeforeDispatch.Cancelled -and @($cancelledBeforeDispatch.Agents | Where-Object { $_.State -eq 'SKIPPED' -and -not $_.Dispatched }).Count -eq 3)
$alreadyCancelled.Dispose()

$oneFailureTransport = {
    param($Request)
    $payload = ConvertFrom-Json -InputObject $Request.Body
    $system = [string]$payload.messages[0].content
    if ($system -match 'You are the Dependency Agent') { throw 'simulated dependency failure' }
    if ($system -match 'You are the Fix Engineer') {
        $context = [string]$payload.messages[1].content
        if ($context -notmatch 'Dependency Agent: FAILED' -or $context -match 'Dependency Agent finding') { throw 'missing-agent handling is incorrect' }
        return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Partial synthesis with one missing agent.' } }) }
    }
    $role = if ($system -match 'You are the Code Analyst') { 'Code Analyst' } else { 'Runtime Expert' }
    return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = "$role finding." } }) }
}
$oneFailureTask = Invoke-GhostZeroOrchestration -ApiKey 'test-only-key' -InputText 'dependency error and code' -Transport $oneFailureTransport -SpecialistTransports (New-GhostTransportCopies $oneFailureTransport)
Assert-Ghost 'one specialist failure remains visible while two findings synthesize' ($oneFailureTask.RequestCount -eq 4 -and @($oneFailureTask.Agents | Where-Object { $_.State -eq 'COMPLETED' }).Count -eq 3 -and @($oneFailureTask.Agents | Where-Object { $_.Id -eq 'dependency-agent' -and $_.State -eq 'FAILED' }).Count -eq 1 -and $oneFailureTask.FinalText -eq 'Partial synthesis with one missing agent.')

$twoFailureTransport = {
    param($Request)
    $payload = ConvertFrom-Json -InputObject $Request.Body
    $system = [string]$payload.messages[0].content
    if ($system -match 'You are the Runtime Expert|You are the Dependency Agent') { throw 'simulated specialist failure' }
    if ($system -match 'You are the Fix Engineer') {
        $context = [string]$payload.messages[1].content
        if ($context -notmatch 'Runtime Expert: FAILED' -or $context -notmatch 'Dependency Agent: FAILED' -or $context -notmatch 'Code Analyst finding') { throw 'one-report limitation is missing' }
        return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Cautious synthesis from one report.' } }) }
    }
    return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Code Analyst finding.' } }) }
}
$twoFailureTask = Invoke-GhostZeroOrchestration -ApiKey 'test-only-key' -InputText 'runtime failure' -Transport $twoFailureTransport -SpecialistTransports (New-GhostTransportCopies $twoFailureTransport)
Assert-Ghost 'two specialist failures synthesize cautiously from one completed report' ($twoFailureTask.RequestCount -eq 4 -and @($twoFailureTask.Agents | Where-Object { $_.State -eq 'COMPLETED' }).Count -eq 2 -and @($twoFailureTask.Agents | Where-Object { $_.State -eq 'FAILED' }).Count -eq 2 -and $twoFailureTask.FinalText -eq 'Cautious synthesis from one report.')

$zeroFailureTransport = {
    param($Request)
    $system = [string](ConvertFrom-Json -InputObject $Request.Body).messages[0].content
    if ($system -notmatch 'You are the Fix Engineer') { throw 'all specialist requests fail' }
    return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Unexpected synthesis should not run.' } }) }
}
$zeroSuccessTask = Invoke-GhostZeroOrchestration -ApiKey 'test-only-key' -InputText 'unavailable provider' -Transport $zeroFailureTransport -SpecialistTransports (New-GhostTransportCopies $zeroFailureTransport)
Assert-Ghost 'zero specialist successes skip Fix Engineer and return failure in three requests' ($zeroSuccessTask.RequestCount -eq 3 -and $zeroSuccessTask.FinalText -eq $null -and $zeroSuccessTask.Message -match 'All specialist agents failed' -and @($zeroSuccessTask.Agents | Where-Object { $_.Id -eq 'fix-engineer' -and $_.State -eq 'SKIPPED' }).Count -eq 1)

$synthesisFailureTransport = {
    param($Request)
    $system = [string](ConvertFrom-Json -InputObject $Request.Body).messages[0].content
    if ($system -match 'You are the Fix Engineer') { throw 'simulated synthesis failure' }
    return [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'Specialist finding.' } }) }
}
$synthesisFailureTask = Invoke-GhostZeroOrchestration -ApiKey 'test-only-key' -InputText 'synthesis failure case' -Transport $synthesisFailureTransport -SpecialistTransports (New-GhostTransportCopies $synthesisFailureTransport)
Assert-Ghost 'Fix Engineer failure is visible and never fabricates a final report' ($synthesisFailureTask.RequestCount -eq 4 -and $synthesisFailureTask.FinalText -eq $null -and @($synthesisFailureTask.Agents | Where-Object { $_.Id -eq 'fix-engineer' -and $_.State -eq 'FAILED' }).Count -eq 1)

$slowTransport = { param($Request) Start-Sleep -Seconds 4; [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'late result' } }) } }
$timeoutWave = Invoke-GhostAgentWave -ApiKey 'test-only-key' -InputText 'timeout case' -SpecialistTransports (New-GhostTransportCopies $slowTransport) -WaveTimeoutSeconds 1
Assert-Ghost 'specialist wave timeout marks dispatched agents failed' ($timeoutWave.TimedOut -and @($timeoutWave.Agents | Where-Object { $_.State -eq 'FAILED' }).Count -eq 3)

$cancelSource = [System.Threading.CancellationTokenSource]::new()
$cancelSource.CancelAfter(250)
$cancelWave = Invoke-GhostAgentWave -ApiKey 'test-only-key' -InputText 'cancel case' -SpecialistTransports (New-GhostTransportCopies $slowTransport) -WaveTimeoutSeconds 10 -CancellationToken $cancelSource.Token
Assert-Ghost 'cooperative cancellation stops dispatched specialists without completing them' ($cancelWave.Cancelled -and @($cancelWave.Agents | Where-Object { $_.State -eq 'FAILED' }).Count -eq 3)
$cancelSource.Dispose()
$cleanupTransport = { param($Request) [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = 'cleanup result' } }) } }
$cleanupWave = Invoke-GhostAgentWave -ApiKey 'test-only-key' -InputText 'cleanup check' -SpecialistTransports (New-GhostTransportCopies $cleanupTransport) -WaveTimeoutSeconds 10
Assert-Ghost 'runspace pool remains usable after timeout and cancellation cleanup' (@($cleanupWave.Agents | Where-Object { $_.State -eq 'COMPLETED' }).Count -eq 3)

$unicodeResponseText = 'didn' + [char]0x2019 + 't render ' + [char]0x2026 + [char]10 + '```powershell' + [char]10 + "Write-Output '" + [char]0x2018 + 'ok' + [char]0x2019 + "'" + [char]10 + '```'
$unicodeTransport = {
    param($Request)
    return [pscustomobject]@{
        choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = $script:UnicodeResponseText } })
    }
}
$script:UnicodeResponseText = $unicodeResponseText
$unicodeResult = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample' -Transport $unicodeTransport
Assert-Ghost 'Unicode and multiline response content is preserved exactly' ($unicodeResult.Success -and $unicodeResult.Text -ceq $unicodeResponseText)

$script:ResponseFixture = [pscustomobject]@{}
$fixtureTransport = { param($Request) return $script:ResponseFixture }
$malformedResponses = @(
    @{ Name = 'missing choices'; Value = [pscustomobject]@{} },
    @{ Name = 'empty choices'; Value = [pscustomobject]@{ choices = @() } },
    @{ Name = 'missing message'; Value = [pscustomobject]@{ choices = @([pscustomobject]@{}) } },
    @{ Name = 'non-text content'; Value = [pscustomobject]@{ choices = @([pscustomobject]@{ message = [pscustomobject]@{ content = [pscustomobject]@{ text = 'private payload detail' } } }) } }
)
foreach ($fixture in $malformedResponses) {
    $script:ResponseFixture = $fixture.Value
    $malformedResult = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample' -Transport $fixtureTransport
    Assert-Ghost "malformed API response ($($fixture.Name)) is handled safely" (-not $malformedResult.Success -and $malformedResult.Message -match 'unexpected response format' -and $malformedResult.Text -eq $null -and $malformedResult.Message -notmatch 'private payload detail')
}

$originalConsoleInputEncoding = [Console]::InputEncoding
$originalConsoleOutputEncoding = [Console]::OutputEncoding
try {
    Set-GhostConsoleEncoding
    Assert-Ghost 'console input and output encoding use UTF-8' ([Console]::InputEncoding.CodePage -eq 65001 -and [Console]::OutputEncoding.CodePage -eq 65001)
}
finally {
    [Console]::InputEncoding = $originalConsoleInputEncoding
    [Console]::OutputEncoding = $originalConsoleOutputEncoding
}

$invalidException = New-Object System.Exception('unauthorized')
$invalidException.Data['HttpStatusCode'] = 401
$invalidTransport = { param($Request) throw $invalidException }
$invalid = Invoke-GroqAnalysis -ApiKey 'invalid-test-key' -InputText 'sample' -Transport $invalidTransport
Assert-Ghost 'invalid key response is safe and classified' (-not $invalid.Success -and $invalid.Message -match 'rejected' -and $invalid.Message -notmatch 'invalid-test-key')

$networkException = [System.Net.WebException]::new('simulated network failure', [System.Net.WebExceptionStatus]::ConnectFailure)
$networkTransport = { param($Request) throw $networkException }
$network = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample' -Transport $networkTransport
Assert-Ghost 'network failure is safe and classified' (-not $network.Success -and $network.Message -match 'network' -and $network.Message -notmatch 'test-key')

$statusTransport = { param($Request) throw $script:ThrownStatusException }
foreach ($case in @(
    @{ Status = 400; Kind = 'http' },
    @{ Status = 403; Kind = 'authentication' },
    @{ Status = 408; Kind = 'timeout' },
    @{ Status = 429; Kind = 'rate-limit' },
    @{ Status = 503; Kind = 'provider' }
)) {
    $script:ThrownStatusException = New-Object System.Exception('simulated provider response')
    $script:ThrownStatusException.Data['HttpStatusCode'] = $case.Status
    $classified = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample' -Transport $statusTransport
    Assert-Ghost "HTTP $($case.Status) classified as $($case.Kind)" (-not $classified.Success -and $classified.Message -match [regex]::Escape($case.Kind) -and $classified.Message -match "HTTP $($case.Status)")
}

$responseException = New-Object System.Exception('simulated response wrapper')
$responseException | Add-Member -MemberType NoteProperty -Name Response -Value ([pscustomobject]@{ StatusCode = 401 })
$responseInfo = Get-GhostFailureInfo -Failure $responseException
Assert-Ghost 'HTTP status extracted from wrapped response' ($responseInfo.Status -eq 401 -and $responseInfo.Kind -eq 'authentication')

$timeoutException = [System.Net.WebException]::new('simulated timeout', [System.Net.WebExceptionStatus]::Timeout)
$timeoutTransport = { param($Request) throw $timeoutException }
$timeout = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample' -Transport $timeoutTransport
Assert-Ghost 'timeout is distinct from network failure' (-not $timeout.Success -and $timeout.Message -match 'timeout' -and $timeout.Message -match 'WebException')

$script:ThrownStatusException = New-Object System.Exception('sensitive response body: Bearer NEVER_DISPLAY_THIS')
$script:ThrownStatusException.Data['HttpStatusCode'] = 400
$redacted = Invoke-GroqAnalysis -ApiKey 'test-key' -InputText 'sample' -Transport $statusTransport
Assert-Ghost 'HTTP exception body and credential-like text are suppressed' ($redacted.Message -notmatch 'NEVER_DISPLAY_THIS' -and $redacted.Message -notmatch 'sensitive response body')

$script:RunnerCalls = 0
$runner = { param($Id) $script:RunnerCalls++; return "ran $Id" }
$cancel = Invoke-GhostDiagnostic -Id 'location' -Approval 'NO' -Runner $runner
Assert-Ghost 'command cancellation does not execute' ($cancel.Cancelled -and -not $cancel.Executed -and -not $cancel.Succeeded -and $script:RunnerCalls -eq 0)
$approved = Invoke-GhostDiagnostic -Id 'location' -Approval 'RUN' -Runner $runner
Assert-Ghost 'command requires exact approval and then runs allowlisted action' ($approved.Executed -and $approved.Succeeded -and $script:RunnerCalls -eq 1)
$unknown = Invoke-GhostDiagnostic -Id 'model-command' -Approval 'RUN' -Runner $runner
Assert-Ghost 'non-allowlisted command is rejected' ($unknown.Cancelled -and $script:RunnerCalls -eq 1)
$failingRunner = { param($Id) throw 'sensitive diagnostic detail' }
$failedDiagnostic = Invoke-GhostDiagnostic -Id 'location' -Approval 'RUN' -Runner $failingRunner
Assert-Ghost 'diagnostic failure is not marked successful or exposed' ($failedDiagnostic.Executed -and -not $failedDiagnostic.Succeeded -and $failedDiagnostic.Output -notmatch 'sensitive diagnostic detail')
$actualDiagnostic = Invoke-GhostDiagnostic -Id 'location' -Approval 'RUN'
Assert-Ghost 'approved read-only diagnostic executes' ($actualDiagnostic.Executed -and $actualDiagnostic.Succeeded -and $actualDiagnostic.Output.Length -gt 0)

Write-Host "`nUnit checks: $script:Passed passed; $script:Failed failed."
if ($script:Failed -gt 0) { exit 1 }

if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable('GROQ_API_KEY', 'Process'))) {
    Write-Host 'LIVE Groq connectivity/error-analysis check: SKIPPED (GROQ_API_KEY is not set in this process).' -ForegroundColor Yellow
}
else {
    Write-Host 'Running one live Groq request using the existing process key; key value will not be displayed.'
    $live = Invoke-GroqAnalysis -ApiKey ([Environment]::GetEnvironmentVariable('GROQ_API_KEY', 'Process')) -InputText "Explain this sample PowerShell error and provide likely causes and a safe fix: Get-Content: Cannot find path '.\settings.json' because it does not exist."
    if ($live.Success) {
        Write-Host 'LIVE Groq connectivity/error-analysis check: PASS' -ForegroundColor Green
        Write-Host 'Live response sections detected:' -NoNewline
        foreach ($section in @('Explanation','Likely causes','Suggested fixes')) {
            if ($live.Text -match [regex]::Escape($section)) { Write-Host " $section" -NoNewline }
        }
        Write-Host ''
    }
    else {
        Write-Host "LIVE Groq connectivity/error-analysis check: FAIL - $($live.Message)" -ForegroundColor Red
        exit 1
    }
}

