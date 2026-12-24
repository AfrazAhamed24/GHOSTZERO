#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'ghostzero.ps1') -NoStart

$script:Passed = 0
$script:Failed = 0
$script:Skipped = 0
$script:FixtureRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('GHOSTZERO-FS-' + [Guid]::NewGuid().ToString('N'))
$script:LinkPaths = New-Object 'System.Collections.Generic.List[string]'
[void][System.IO.Directory]::CreateDirectory($script:FixtureRoot)

function Assert-GhostFs {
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

function Assert-GhostFsThrows {
    param(
        [string]$Name,
        [scriptblock]$Action,
        [string]$MessagePattern
    )
    $threw = $false
    $messageMatched = $false
    try {
        & $Action | Out-Null
    }
    catch {
        $threw = $true
        $messageMatched = $_.Exception.Message -match $MessagePattern
    }
    Assert-GhostFs $Name ($threw -and $messageMatched)
}

function New-GhostFsWorkspace {
    param([string]$Name = 'workspace')
    $path = Join-Path $script:FixtureRoot ($Name + '-' + [Guid]::NewGuid().ToString('N'))
    [void][System.IO.Directory]::CreateDirectory($path)
    return New-GhostWorkspaceContext -Path $path
}

function Close-GhostFsWorkspace {
    param([object]$Workspace)
    if ($null -ne $Workspace) {
        try { Close-GhostWorkspaceContext -Workspace $Workspace | Out-Null } catch { }
    }
}

if ($null -eq ('GhostZeroFilesystemTestLinks' -as [type])) {
    Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
using System;

public static class GhostZeroFilesystemTestLinks
{
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool CreateSymbolicLink(string linkPath, string targetPath, int flags);

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool CreateHardLink(string linkPath, string existingFilePath, IntPtr securityAttributes);
}
'@ -Language CSharp -ErrorAction Stop
}

function Invoke-GhostFsControlledOperation {
    param(
        [string]$WorkspacePath,
        [string]$Operation,
        [string]$RelativePath = '.',
        [string]$Query = 'needle',
        [string]$HookStage,
        [string]$HookName = '',
        [scriptblock]$Mutation,
        [switch]$ThrowAfterHook
    )

    $gate = New-Object System.Threading.ManualResetEvent($false)
    $resume = New-Object System.Threading.ManualResetEvent($false)
    $handles = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $worker = {
        param($ScriptPath, $RootPath, $OperationName, $Path, $SearchText, $ExpectedStage, $ExpectedName, $Gate, $Resume, $HandleQueue, $ThrowAfter)
        $ErrorActionPreference = 'Stop'
        . $ScriptPath -NoStart
        $stageToMatch = $ExpectedStage
        $nameToMatch = $ExpectedName
        $gateToSet = $Gate
        $resumeToWait = $Resume
        $handlesToCapture = $HandleQueue
        $throwAfterHook = [bool]$ThrowAfter
        $script:GhostWorkspaceTestSeam = {
            param($Stage, $Data)
            if ($Stage -ne $stageToMatch) { return }

            $observedName = ''
            if ($null -ne $Data.PSObject.Properties['Name']) {
                $observedName = [string]$Data.Name
            }
            elseif ($null -ne $Data.PSObject.Properties['Entry']) {
                $observedName = [string]$Data.Entry.Name
            }
            if (-not [string]::IsNullOrEmpty($nameToMatch) -and $observedName -cne $nameToMatch) { return }

            if ($null -ne $Data.PSObject.Properties['RootHandle']) {
                $handlesToCapture.Enqueue($Data.RootHandle)
            }
            if ($null -ne $Data.PSObject.Properties['Handle']) {
                $handlesToCapture.Enqueue($Data.Handle)
            }
            $gateToSet.Set()
            if (-not $resumeToWait.WaitOne(15000)) {
                throw [System.TimeoutException]::new('Controlled test synchronization timed out.')
            }
            if ($throwAfterHook) {
                throw [System.IO.IOException]::new('Injected test failure after native handle acquisition.')
            }
        }.GetNewClosure()

        $workspace = $null
        try {
            $workspace = New-GhostWorkspaceContext -Path $RootPath
            $record = $script:GhostWorkspaceSessions[$workspace.WorkspaceId]
            $HandleQueue.Enqueue($record.RootHandle)
            $result = $null
            if ($OperationName -eq 'listing') {
                $result = Get-GhostWorkspaceListing -Workspace $workspace -Recurse
            }
            elseif ($OperationName -eq 'search') {
                $result = Search-GhostWorkspaceText -Workspace $workspace -RelativePath $Path -Query $SearchText
            }
            elseif ($OperationName -eq 'read') {
                $result = Read-GhostWorkspaceFile -Workspace $workspace -RelativePath $Path
            }
            [pscustomobject]@{ Success = $true; Value = $result; Error = $null }
        }
        catch {
            [pscustomobject]@{ Success = $false; Value = $null; Error = $_.Exception.Message }
        }
        finally {
            if ($null -ne $workspace) { Close-GhostWorkspaceContext -Workspace $workspace | Out-Null }
        }
    }

    $runspace = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $powerShell = [System.Management.Automation.PowerShell]::Create()
    $powerShell.Runspace = $runspace
    $runspace.Open()
    $async = $null
    $mutationSucceeded = $false
    $mutationError = $null
    try {
        $powerShell.AddScript($worker.ToString()) | Out-Null
        $powerShell.AddArgument((Join-Path $root 'ghostzero.ps1')) | Out-Null
        $powerShell.AddArgument($WorkspacePath) | Out-Null
        $powerShell.AddArgument($Operation) | Out-Null
        $powerShell.AddArgument($RelativePath) | Out-Null
        $powerShell.AddArgument($Query) | Out-Null
        $powerShell.AddArgument($HookStage) | Out-Null
        $powerShell.AddArgument($HookName) | Out-Null
        $powerShell.AddArgument($gate) | Out-Null
        $powerShell.AddArgument($resume) | Out-Null
        $powerShell.AddArgument($handles) | Out-Null
        $powerShell.AddArgument([bool]$ThrowAfterHook) | Out-Null
        $async = $powerShell.BeginInvoke()

        $reachedHook = $gate.WaitOne(10000)
        if ($reachedHook -and $null -ne $Mutation) {
            try {
                $MutationSucceeded = [bool](& $Mutation)
            }
            catch {
                $mutationError = $_.Exception.Message
            }
        }
        $resume.Set() | Out-Null
        $workerError = $null
        try {
            $output = @($powerShell.EndInvoke($async))
        }
        catch {
            $workerError = $_.Exception.ToString()
            $output = @()
        }
        return [pscustomobject]@{
            ReachedHook = $reachedHook
            MutationSucceeded = $MutationSucceeded
            MutationError = $mutationError
            WorkerResult = if ($output.Count -gt 0) { $output[-1] } else { $null }
            WorkerError = $workerError
            Handles = @($handles.ToArray())
        }
    }
    finally {
        $resume.Set() | Out-Null
        if ($null -ne $async -and $async.IsCompleted -eq $false) {
            try { $powerShell.EndInvoke($async) | Out-Null } catch { }
        }
        $powerShell.Dispose()
        $runspace.Dispose()
        $gate.Dispose()
        $resume.Dispose()
    }
}

$workspaces = New-Object 'System.Collections.Generic.List[object]'
try {
    $workspacePath = Join-Path $script:FixtureRoot ('valid-' + [Guid]::NewGuid().ToString('N'))
    [void][System.IO.Directory]::CreateDirectory($workspacePath)
    $workspace = New-GhostWorkspaceContext -Path $workspacePath
    $workspaces.Add($workspace)
    Assert-GhostFs 'explicit workspace selection canonicalizes and records root' (
        [string]::Equals($workspace.RootPath, [System.IO.Path]::GetFullPath($workspacePath), [System.StringComparison]::OrdinalIgnoreCase)
    )
    $secondWorkspacePath = Join-Path $script:FixtureRoot ('second-' + [Guid]::NewGuid().ToString('N'))
    [void][System.IO.Directory]::CreateDirectory($secondWorkspacePath)
    Assert-GhostFsThrows 'a task cannot switch workspace after selection' {
        New-GhostWorkspaceContext -Path $secondWorkspacePath
    } 'already has an active workspace'

    [void][System.IO.Directory]::CreateDirectory((Join-Path $workspacePath 'src'))
    [System.IO.File]::WriteAllText((Join-Path $workspacePath 'src\app.txt'), "first line`nneedle is here`nlast line", [System.Text.UTF8Encoding]::new($false))
    $listing = Get-GhostWorkspaceListing -Workspace $workspace -RelativePath '.' -Recurse
    Assert-GhostFs 'bounded directory listing returns workspace-relative entries' (
        $listing.Entries.Count -eq 2 -and @($listing.Entries | Where-Object { $_.RelativePath -eq 'src\app.txt' }).Count -eq 1
    )
    $repeatedListing = Get-GhostWorkspaceListing -Workspace $workspace -RelativePath '.' -Recurse
    Assert-GhostFs 'repeated enumeration restarts from the beginning of the pinned directory' (
        $repeatedListing.Entries.Count -eq 2 -and @($repeatedListing.Entries | Where-Object { $_.RelativePath -eq 'src\app.txt' }).Count -eq 1
    )
    $read = Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'src\app.txt'
    Assert-GhostFs 'eligible UTF-8 file read preserves text' ($read.Text -match 'needle is here' -and $read.Encoding -eq 'utf-8')
    $dotRelativeRead = Read-GhostWorkspaceFile -Workspace $workspace -RelativePath '.\src\app.txt'
    Assert-GhostFs 'current-directory prefixes normalize within the selected workspace' ($dotRelativeRead.RelativePath -eq 'src\app.txt')
    $search = Search-GhostWorkspaceText -Workspace $workspace -RelativePath 'src' -Query 'needle'
    Assert-GhostFs 'literal text search returns relative path, line number and bounded snippet' (
        $search.Matches.Count -eq 1 -and $search.Matches[0].RelativePath -eq 'src\app.txt' -and $search.Matches[0].LineNumber -eq 2 -and $search.Matches[0].Snippet -match 'needle'
    )
    $manyMatches = Join-Path $workspace.RootPath 'src\many.txt'
    [System.IO.File]::WriteAllText($manyMatches, ((1..101 | ForEach-Object { 'needle' }) -join "`n"), [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'search result count is bounded' {
        Search-GhostWorkspaceText -Workspace $workspace -RelativePath 'src\many.txt' -Query 'needle'
    } '100 results'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'paths'
    $workspaces.Add($workspace)
    Assert-GhostFsThrows 'parent-directory traversal is rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath '..\outside.txt'
    } 'traversal'
    $externalPath = Join-Path $script:FixtureRoot 'outside.txt'
    [System.IO.File]::WriteAllText($externalPath, 'outside', [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'absolute path outside the workspace is rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath $externalPath
    } 'relative paths'

    $excludedDirectory = Join-Path $workspace.RootPath 'node_modules'
    [void][System.IO.Directory]::CreateDirectory($excludedDirectory)
    [System.IO.File]::WriteAllText((Join-Path $excludedDirectory 'package.txt'), 'hidden', [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'excluded directory cannot be addressed directly' {
        Get-GhostWorkspaceListing -Workspace $workspace -RelativePath 'node_modules'
    } 'excluded'
    $rootListing = Get-GhostWorkspaceListing -Workspace $workspace
    Assert-GhostFs 'excluded directories do not appear in listings' (@($rootListing.Entries | Where-Object { $_.Name -eq 'node_modules' }).Count -eq 0)
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'sensitive'
    $workspaces.Add($workspace)
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath '.env.local'), 'PASSWORD=not-for-model', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'id_rsa'), 'private key data', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'appsettings.json'), '{"api_key":"ghp_abcdefghijklmnopqrstuvwxyz123456"}', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'database.config'), 'DATABASE_URL=postgresql://ghost_user:db-secret-123@db.example.internal:5432/ghostzero', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'connection.config'), 'Server=db.example.internal;User ID=ghost_user;Password=db-secret-123;Database=ghostzero', [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'environment credential variants are blocked' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath '.env.local'
    } 'credentials'
    Assert-GhostFsThrows 'private-key files are blocked' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'id_rsa'
    } 'private key'
    Assert-GhostFsThrows 'configuration content containing a credential is not exposed' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'appsettings.json'
    } 'credentials'
    Assert-GhostFsThrows 'DATABASE_URL connection credentials are not exposed' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'database.config'
    } 'credentials'
    Assert-GhostFsThrows 'inline SQL connection-string credentials are not exposed' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'connection.config'
    } 'credentials'
    $sensitiveSearch = Search-GhostWorkspaceText -Workspace $workspace -Query 'ghp_'
    Assert-GhostFs 'search does not return credential-like content' ($sensitiveSearch.Matches.Count -eq 0)
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'binary'
    $workspaces.Add($workspace)
    [System.IO.File]::WriteAllBytes((Join-Path $workspace.RootPath 'image.dat'), [byte[]]@(0, 1, 2, 0, 255))
    Assert-GhostFsThrows 'binary files are rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'image.dat'
    } 'binary'
    [System.IO.File]::WriteAllBytes((Join-Path $workspace.RootPath 'unsupported.txt'), [byte[]]@(0xFF, 0xFE, 0x00, 0x00, 0x41, 0x00, 0x00, 0x00))
    Assert-GhostFsThrows 'unsupported UTF-32 encoding is rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'unsupported.txt'
    } 'Unsupported text encoding'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'oversized'
    $workspaces.Add($workspace)
    [System.IO.File]::WriteAllBytes((Join-Path $workspace.RootPath 'large.bin'), (New-Object byte[] (1MB + 1)))
    Assert-GhostFsThrows 'files above 1 MiB are rejected before extraction' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'large.bin'
    } '1 MiB'
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'long.txt'), ('x' * 16385), [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'extracted text above 16 KiB is rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'long.txt'
    } '16 KiB'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'entry-limit'
    $workspaces.Add($workspace)
    for ($index = 0; $index -lt 200; $index++) {
        [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath ("file{0:D3}.txt" -f $index)), 'x', [System.Text.UTF8Encoding]::new($false))
    }
    $exactEntryListing = Get-GhostWorkspaceListing -Workspace $workspace
    Assert-GhostFs 'directory listings allow exactly 200 child entries' ($exactEntryListing.Entries.Count -eq 200)
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'file200.txt'), 'x', [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'directory listings reject more than 200 entries' {
        Get-GhostWorkspaceListing -Workspace $workspace
    } '200 entries'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'multi-batch-listing'
    $workspaces.Add($workspace)
    for ($index = 0; $index -lt 170; $index++) {
        $longName = ('n' * 140) + ('{0:D3}.txt' -f $index)
        [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath $longName), 'x', [System.Text.UTF8Encoding]::new($false))
    }
    $multiBatchEntry = $script:GhostWorkspaceSessions[$workspace.WorkspaceId]
    $multiBatchListing = Get-GhostWorkspaceDirectoryEntries -DirectoryHandle $multiBatchEntry.RootHandle
    Assert-GhostFs 'handle enumeration continues across native buffer batches' (@($multiBatchListing | Where-Object { $_.Name -notin @('.', '..') }).Count -eq 170)
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'depth-limit'
    $workspaces.Add($workspace)
    $deepDirectory = Join-Path $workspace.RootPath 'a\b\c\d'
    [void][System.IO.Directory]::CreateDirectory($deepDirectory)
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'a\b\c\allowed.txt'), 'in-depth', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText((Join-Path $deepDirectory 'too-deep.txt'), 'beyond-depth', [System.Text.UTF8Encoding]::new($false))
    Assert-GhostFsThrows 'directory depth greater than three is rejected' {
        Get-GhostWorkspaceListing -Workspace $workspace -RelativePath 'a\b\c\d'
    } 'depth'
    $boundedDepthListing = Get-GhostWorkspaceListing -Workspace $workspace -RelativePath '.' -Recurse
    Assert-GhostFs 'recursive listing includes depth-three files but excludes deeper directories' (
        @($boundedDepthListing.Entries | Where-Object { $_.RelativePath -eq 'a\b\c\allowed.txt' }).Count -eq 1 -and
        @($boundedDepthListing.Entries | Where-Object { $_.RelativePath -eq 'a\b\c\d' }).Count -eq 0
    )
    $boundedDepthSearch = Search-GhostWorkspaceText -Workspace $workspace -Query 'beyond-depth'
    Assert-GhostFs 'recursive search does not enter directories deeper than three' ($boundedDepthSearch.Matches.Count -eq 0)
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'file-context-limit'
    $workspaces.Add($workspace)
    for ($index = 0; $index -lt 21; $index++) {
        [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath ("small{0:D2}.txt" -f $index)), 'needle', [System.Text.UTF8Encoding]::new($false))
    }
    Assert-GhostFsThrows 'model context cannot include more than 20 distinct files' {
        Search-GhostWorkspaceText -Workspace $workspace -Query 'needle'
    } '20 files'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'action-limit'
    $workspaces.Add($workspace)
    for ($index = 0; $index -lt 8; $index++) {
        Get-GhostWorkspaceListing -Workspace $workspace | Out-Null
    }
    Assert-GhostFsThrows 'workspace context enforces the eight-action ceiling' {
        Get-GhostWorkspaceListing -Workspace $workspace
    } '8 read/search actions'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'character-context-limit'
    $workspaces.Add($workspace)
    for ($index = 0; $index -lt 4; $index++) {
        [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath ("chunk{0}.txt" -f $index)), ('x' * 13000), [System.Text.UTF8Encoding]::new($false))
    }
    Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'chunk0.txt' | Out-Null
    Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'chunk1.txt' | Out-Null
    Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'chunk2.txt' | Out-Null
    Assert-GhostFsThrows 'aggregate model context over 48,000 characters is rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'chunk3.txt'
    } '48,000 characters'
    Close-GhostFsWorkspace $workspace

    $workspace = New-GhostFsWorkspace 'revalidation'
    $workspaces.Add($workspace)
    [System.IO.File]::WriteAllText((Join-Path $workspace.RootPath 'inside.txt'), 'safe', [System.Text.UTF8Encoding]::new($false))
    $originalRoot = $workspace.RootPath
    $workspace.RootPath = $script:FixtureRoot
    Assert-GhostFsThrows 'workspace root mutation after selection is rejected' {
        Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'outside.txt'
    } 'changed after selection'
    $workspace.RootPath = $originalRoot
    Close-GhostFsWorkspace $workspace

    $rootReplacementPath = Join-Path $script:FixtureRoot 'root-replacement'
    $rootMovedPath = Join-Path $script:FixtureRoot 'root-replacement-moved'
    [void][System.IO.Directory]::CreateDirectory($rootReplacementPath)
    [System.IO.File]::WriteAllText((Join-Path $rootReplacementPath 'original-root.txt'), 'original-root-marker', [System.Text.UTF8Encoding]::new($false))
    $rootReplacementRace = Invoke-GhostFsControlledOperation -WorkspacePath $rootReplacementPath -Operation 'listing' -HookStage 'AfterWorkspaceSelected' -Mutation {
        try {
            [System.IO.Directory]::Move($rootReplacementPath, $rootMovedPath)
            [void][System.IO.Directory]::CreateDirectory($rootReplacementPath)
            [System.IO.File]::WriteAllText((Join-Path $rootReplacementPath 'replacement-root.txt'), 'replacement-root-marker', [System.Text.UTF8Encoding]::new($false))
            return $true
        }
        catch {
            return $false
        }
    }.GetNewClosure()
    $rootEntries = @($rootReplacementRace.WorkerResult.Value.Entries | ForEach-Object { $_.Name })
    $rootReplacementBlocked = -not $rootReplacementRace.MutationSucceeded -and
        [System.IO.File]::Exists((Join-Path $rootReplacementPath 'original-root.txt')) -and
        -not [System.IO.File]::Exists((Join-Path $rootReplacementPath 'replacement-root.txt'))
    $rootReplacementCompleted = $rootReplacementRace.MutationSucceeded -and
        [System.IO.File]::Exists((Join-Path $rootMovedPath 'original-root.txt')) -and
        [System.IO.File]::Exists((Join-Path $rootReplacementPath 'replacement-root.txt'))
    Assert-GhostFs 'workspace root replacement cannot switch the pinned root identity' (
        $rootReplacementRace.ReachedHook -and
        $rootReplacementRace.WorkerResult.Success -and
        $rootEntries -contains 'original-root.txt' -and
        $rootEntries -notcontains 'replacement-root.txt' -and
        ($rootReplacementBlocked -or $rootReplacementCompleted)
    )
    Assert-GhostFs 'workspace root handle is disposed after the task' (
        @($rootReplacementRace.Handles | Where-Object { -not $_.IsClosed }).Count -eq 0
    )

    $childReplacementPath = Join-Path $script:FixtureRoot 'child-replacement'
    [void][System.IO.Directory]::CreateDirectory($childReplacementPath)
    [System.IO.File]::WriteAllText((Join-Path $childReplacementPath 'victim.txt'), 'original-child', [System.Text.UTF8Encoding]::new($false))
    $childReplacementRace = Invoke-GhostFsControlledOperation -WorkspacePath $childReplacementPath -Operation 'listing' -HookStage 'BeforeChildOpen' -HookName 'victim.txt' -Mutation {
        try {
            [System.IO.File]::Move((Join-Path $childReplacementPath 'victim.txt'), (Join-Path $childReplacementPath 'moved-victim.txt'))
            [System.IO.File]::WriteAllText((Join-Path $childReplacementPath 'victim.txt'), 'replacement-child', [System.Text.UTF8Encoding]::new($false))
            return $true
        }
        catch {
            return $false
        }
    }.GetNewClosure()
    Assert-GhostFs 'child replacement between enumeration and open fails identity validation' (
        $childReplacementRace.ReachedHook -and
        $childReplacementRace.MutationSucceeded -and
        -not $childReplacementRace.WorkerResult.Success
    )

    $directoryReplacementPath = Join-Path $script:FixtureRoot 'directory-replacement'
    $directoryMovedPath = Join-Path $script:FixtureRoot 'directory-replacement-moved'
    [void][System.IO.Directory]::CreateDirectory((Join-Path $directoryReplacementPath 'child-dir'))
    [System.IO.File]::WriteAllText((Join-Path $directoryReplacementPath 'child-dir\original.txt'), 'original-directory', [System.Text.UTF8Encoding]::new($false))
    $directoryReplacementRace = Invoke-GhostFsControlledOperation -WorkspacePath $directoryReplacementPath -Operation 'listing' -HookStage 'BeforeChildOpen' -HookName 'child-dir' -Mutation {
        try {
            [System.IO.Directory]::Move((Join-Path $directoryReplacementPath 'child-dir'), $directoryMovedPath)
            [void][System.IO.Directory]::CreateDirectory((Join-Path $directoryReplacementPath 'child-dir'))
            [System.IO.File]::WriteAllText((Join-Path $directoryReplacementPath 'child-dir\replacement.txt'), 'replacement-directory', [System.Text.UTF8Encoding]::new($false))
            return $true
        }
        catch {
            return $false
        }
    }.GetNewClosure()
    Assert-GhostFs 'directory rename and replacement cannot redirect recursive listing' (
        $directoryReplacementRace.ReachedHook -and
        $directoryReplacementRace.MutationSucceeded -and
        -not $directoryReplacementRace.WorkerResult.Success
    )

    $junctionRacePath = Join-Path $script:FixtureRoot 'junction-substitution'
    $junctionRaceOutside = Join-Path $script:FixtureRoot 'junction-substitution-outside'
    $junctionRaceMoved = Join-Path $script:FixtureRoot 'junction-substitution-moved'
    $junctionRaceStaged = Join-Path $script:FixtureRoot 'junction-substitution-staged'
    [void][System.IO.Directory]::CreateDirectory((Join-Path $junctionRacePath 'child-dir'))
    [void][System.IO.Directory]::CreateDirectory($junctionRaceOutside)
    [System.IO.File]::WriteAllText((Join-Path $junctionRaceOutside 'external-sentinel.txt'), 'external-junction-sentinel', [System.Text.UTF8Encoding]::new($false))
    try {
        New-Item -ItemType Junction -Path $junctionRaceStaged -Target $junctionRaceOutside -ErrorAction Stop | Out-Null
        $script:LinkPaths.Add($junctionRaceStaged)
    }
    catch {
        $script:Skipped++
        Write-Host "SKIP junction substitution fixture unavailable: $($_.Exception.GetType().Name): $($_.Exception.Message)" -ForegroundColor Yellow
    }
    $junctionRace = if ([System.IO.Directory]::Exists($junctionRaceStaged)) {
        Invoke-GhostFsControlledOperation -WorkspacePath $junctionRacePath -Operation 'listing' -HookStage 'BeforeChildOpen' -HookName 'child-dir' -Mutation {
        try {
            [System.IO.Directory]::Move((Join-Path $junctionRacePath 'child-dir'), $junctionRaceMoved)
            [System.IO.Directory]::Move($junctionRaceStaged, (Join-Path $junctionRacePath 'child-dir'))
            return $true
        }
        catch {
            return $false
        }
        }.GetNewClosure()
    }
    else { $null }
    if ($null -ne $junctionRace) {
        Assert-GhostFs 'junction substitution between enumeration and open fails closed' (
            $junctionRace.ReachedHook -and
            $junctionRace.MutationSucceeded -and
            -not $junctionRace.WorkerResult.Success -and
            ($junctionRace.WorkerResult.Error -notmatch 'external-sentinel')
        )
    }

    $symlinkRacePath = Join-Path $script:FixtureRoot 'symlink-substitution'
    $symlinkRaceOutside = Join-Path $script:FixtureRoot 'symlink-substitution-outside'
    $symlinkRaceMoved = Join-Path $script:FixtureRoot 'symlink-substitution-moved'
    [void][System.IO.Directory]::CreateDirectory((Join-Path $symlinkRacePath 'child-dir'))
    [void][System.IO.Directory]::CreateDirectory($symlinkRaceOutside)
    [System.IO.File]::WriteAllText((Join-Path $symlinkRaceOutside 'external-sentinel.txt'), 'external-symlink-sentinel', [System.Text.UTF8Encoding]::new($false))
    $symlinkRace = Invoke-GhostFsControlledOperation -WorkspacePath $symlinkRacePath -Operation 'listing' -HookStage 'BeforeChildOpen' -HookName 'child-dir' -Mutation {
        try {
            [System.IO.Directory]::Move((Join-Path $symlinkRacePath 'child-dir'), $symlinkRaceMoved)
            if (-not [GhostZeroFilesystemTestLinks]::CreateSymbolicLink((Join-Path $symlinkRacePath 'child-dir'), $symlinkRaceOutside, 3)) {
                return $false
            }
            return $true
        }
        catch {
            return $false
        }
    }.GetNewClosure()
    Assert-GhostFs 'symbolic-link substitution between enumeration and open fails closed' (
        $symlinkRace.ReachedHook -and
        $symlinkRace.MutationSucceeded -and
        -not $symlinkRace.WorkerResult.Success -and
        ($symlinkRace.WorkerResult.Error -notmatch 'external-sentinel')
    )

    $searchReplacementPath = Join-Path $script:FixtureRoot 'search-replacement'
    $searchOutsidePath = Join-Path $script:FixtureRoot 'search-replacement-outside.txt'
    [void][System.IO.Directory]::CreateDirectory($searchReplacementPath)
    [System.IO.File]::WriteAllText((Join-Path $searchReplacementPath 'target.txt'), 'in-workspace-needle', [System.Text.UTF8Encoding]::new($false))
    [System.IO.File]::WriteAllText($searchOutsidePath, 'external-search-sentinel', [System.Text.UTF8Encoding]::new($false))
    $searchReplacementRace = Invoke-GhostFsControlledOperation -WorkspacePath $searchReplacementPath -Operation 'search' -RelativePath '.' -Query 'external-search-sentinel' -HookStage 'BeforeChildOpen' -HookName 'target.txt' -Mutation {
        try {
            [System.IO.File]::Move((Join-Path $searchReplacementPath 'target.txt'), (Join-Path $searchReplacementPath 'moved-target.txt'))
            if (-not [GhostZeroFilesystemTestLinks]::CreateSymbolicLink((Join-Path $searchReplacementPath 'target.txt'), $searchOutsidePath, 2)) {
                return $false
            }
            return $true
        }
        catch {
            return $false
        }
    }.GetNewClosure()
    Assert-GhostFs 'search cannot read an outside file substituted after enumeration' (
        $searchReplacementRace.ReachedHook -and
        $searchReplacementRace.MutationSucceeded -and
        ((-not $searchReplacementRace.WorkerResult.Success) -or
            $searchReplacementRace.WorkerResult.Value.Matches.Count -eq 0)
    )

    $fileRenamePath = Join-Path $script:FixtureRoot 'file-rename-after-open'
    [void][System.IO.Directory]::CreateDirectory($fileRenamePath)
    [System.IO.File]::WriteAllText((Join-Path $fileRenamePath 'file.txt'), 'pinned-file-content', [System.Text.UTF8Encoding]::new($false))
    $fileRenameRace = Invoke-GhostFsControlledOperation -WorkspacePath $fileRenamePath -Operation 'read' -RelativePath 'file.txt' -HookStage 'AfterChildOpen' -HookName 'file.txt' -Mutation {
        try {
            [System.IO.File]::Move((Join-Path $fileRenamePath 'file.txt'), (Join-Path $fileRenamePath 'moved-file.txt'))
            return $true
        }
        catch {
            return $false
        }
    }.GetNewClosure()
    Assert-GhostFs 'file rename after open cannot change the pinned object contents' (
        $fileRenameRace.ReachedHook -and
        $fileRenameRace.WorkerResult.Success -and
        $fileRenameRace.WorkerResult.Value.Text -eq 'pinned-file-content'
    )

    $cleanupPath = Join-Path $script:FixtureRoot 'handle-cleanup'
    [void][System.IO.Directory]::CreateDirectory($cleanupPath)
    [System.IO.File]::WriteAllText((Join-Path $cleanupPath 'cleanup.txt'), 'cleanup-content', [System.Text.UTF8Encoding]::new($false))
    $cleanupRace = Invoke-GhostFsControlledOperation -WorkspacePath $cleanupPath -Operation 'read' -RelativePath 'cleanup.txt' -HookStage 'AfterChildOpen' -HookName 'cleanup.txt' -ThrowAfterHook
    Assert-GhostFs 'all pinned and child handles close after injected failure' (
        $cleanupRace.ReachedHook -and
        -not $cleanupRace.WorkerResult.Success -and
        $cleanupRace.Handles.Count -ge 2 -and
        @($cleanupRace.Handles | Where-Object { -not $_.IsClosed }).Count -eq 0
    )

    $workspace = New-GhostFsWorkspace 'links'
    $workspaces.Add($workspace)
    $outsideDirectory = Join-Path $script:FixtureRoot 'link-target'
    [void][System.IO.Directory]::CreateDirectory($outsideDirectory)
    [System.IO.File]::WriteAllText((Join-Path $outsideDirectory 'outside.txt'), 'outside', [System.Text.UTF8Encoding]::new($false))

    $symbolicLinkPath = Join-Path $workspace.RootPath 'symbolic-link'
    $script:LinkPaths.Add($symbolicLinkPath)
    $symbolicLinkCreated = [GhostZeroFilesystemTestLinks]::CreateSymbolicLink($symbolicLinkPath, $outsideDirectory, 3)
    if ($symbolicLinkCreated) {
        Assert-GhostFsThrows 'symbolic link traversal is rejected' {
            Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'symbolic-link\outside.txt'
        } 'reparse point|could not be opened'
    }
    else {
        $script:Skipped++
        $symbolicLinkError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        Write-Host "SKIP symbolic link fixture unavailable (Windows error $symbolicLinkError)." -ForegroundColor Yellow
    }

    $junctionPath = Join-Path $workspace.RootPath 'junction-link'
    $script:LinkPaths.Add($junctionPath)
    try {
        New-Item -ItemType Junction -Path $junctionPath -Target $outsideDirectory -ErrorAction Stop | Out-Null
        Assert-GhostFsThrows 'junction traversal is rejected' {
            Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'junction-link\outside.txt'
        } 'reparse point'
    }
    catch {
        $script:Skipped++
        Write-Host "SKIP junction fixture unavailable: $($_.Exception.GetType().Name)" -ForegroundColor Yellow
    }

    $hardLinkPath = Join-Path $workspace.RootPath 'hard-link.txt'
    $hardLinkSource = Join-Path $outsideDirectory 'outside.txt'
    $hardLinkCreated = [GhostZeroFilesystemTestLinks]::CreateHardLink($hardLinkPath, $hardLinkSource, [IntPtr]::Zero)
    if ($hardLinkCreated) {
        Assert-GhostFsThrows 'hard links to files outside the workspace are rejected' {
            Read-GhostWorkspaceFile -Workspace $workspace -RelativePath 'hard-link.txt'
        } 'multiple hard links'
        Assert-GhostFsThrows 'hard-linked files cannot be edited through the workspace' {
            Invoke-GhostWorkspaceEditTransaction -Workspace $workspace -Changes @(
                [pscustomobject]@{ path = 'hard-link.txt'; content = 'edited-through-link' }
            ) -Approval { param($Preview) return $true }
        } 'multiple hard links'
        Assert-GhostFs 'hard-link edit rejection preserves the external target' (
            [System.IO.File]::ReadAllText($hardLinkSource) -eq 'outside'
        )
    }
    else {
        $script:Skipped++
        $hardLinkError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        Write-Host "SKIP hard-link fixture unavailable (Windows error $hardLinkError)." -ForegroundColor Yellow
    }
    Close-GhostFsWorkspace $workspace

    Write-Host "`nFilesystem checks: $script:Passed passed; $script:Failed failed; $script:Skipped skipped."
}
finally {
    foreach ($workspace in $workspaces) { Close-GhostFsWorkspace $workspace }
    foreach ($linkPath in $script:LinkPaths) {
        try {
            [System.IO.Directory]::Delete($linkPath, $false)
        }
        catch {
            try { [System.IO.File]::Delete($linkPath) } catch { }
        }
    }
    if ([System.IO.Directory]::Exists($script:FixtureRoot)) {
        Remove-Item -LiteralPath $script:FixtureRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if ($script:Failed -gt 0) { exit 1 }
