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

$banner = Get-GhostZeroBanner
Assert-Ghost 'CLI startup banner' ($banner -match 'GHOSTZERO' -and $banner -match 'Groq')

$parsed = ConvertFrom-GhostInputLines -Lines @('error line', '', 'code line', ':done', 'ignored line')
Assert-Ghost 'multiline input and sentinel' ($parsed -ceq "error line`n`ncode line")
$missingSentinelFailed = $false
try { ConvertFrom-GhostInputLines -Lines @('error line') | Out-Null } catch { $missingSentinelFailed = $true }
Assert-Ghost 'input requires sentinel' $missingSentinelFailed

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
Assert-Ghost 'command cancellation does not execute' ($cancel.Cancelled -and -not $cancel.Executed -and $script:RunnerCalls -eq 0)
$approved = Invoke-GhostDiagnostic -Id 'location' -Approval 'RUN' -Runner $runner
Assert-Ghost 'command requires exact approval and then runs allowlisted action' ($approved.Executed -and $script:RunnerCalls -eq 1)
$unknown = Invoke-GhostDiagnostic -Id 'model-command' -Approval 'RUN' -Runner $runner
Assert-Ghost 'non-allowlisted command is rejected' ($unknown.Cancelled -and $script:RunnerCalls -eq 1)
$actualDiagnostic = Invoke-GhostDiagnostic -Id 'location' -Approval 'RUN'
Assert-Ghost 'approved read-only diagnostic executes' ($actualDiagnostic.Executed -and $actualDiagnostic.Output.Length -gt 0)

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

