[CmdletBinding()]
param(
    [ValidateSet('Validate','Init','Approve','Preflight','Preview','Apply','ConfigureEntra','InviteGuest',
        'Publish','Restart','Readback','Verify','Accept','Finalize','RemoveGuestAssignment','RestoreGuestAssignment',
        'ScaleTwo','ScaleOne','ObserveScale','HumanReserve','ReviewPackage','PreviewTeardown','Teardown','DirectoryCleanup')]
    [string]$Action = 'Validate',
    [ValidateRange(1,3)][int]$Gate = 1,
    [string]$TargetFile,
    [switch]$Cloud,
    [switch]$Apply,
    [switch]$FunctionsOnly,
    [string]$Acknowledgement,
    [string]$CostAcknowledgement,
    [string]$EvidenceFile,
    [string]$GuestEmail,
    [string]$FunctionsHostVersion,
    [string]$PreviousPackageHash,
    [ValidateSet('api','signin','refresh','delay')][string]$Kind = 'api',
    [ValidateRange(1,80)][int]$Count = 1
)

. (Join-Path $PSScriptRoot 'Common.ps1')
. (Join-Path $PSScriptRoot 'Directory.ps1')
. (Join-Path $PSScriptRoot 'Hosting.ps1')
. (Join-Path $PSScriptRoot 'Verification.ps1')

if ($FunctionsOnly -and ($Action -ne 'Publish' -or $Gate -ne 3)) {
    throw 'FunctionsOnly is only for an explicitly reviewed gate3 Publish repair.'
}
$operationName = if ($FunctionsOnly) { 'PublishFunctionsRepair' } else { $Action }
if ($Action -eq 'Validate') { & (Join-Path $PSScriptRoot 'validate.ps1'); return }
if (-not $TargetFile) { throw 'Explicit external TargetFile required.' }
$target = Read-Target $TargetFile
try {
    if ($Action -eq 'ReviewPackage' -and ($Cloud -or $Apply -or $Acknowledgement -cne $target.resourceGroup)) {
        throw 'ReviewPackage is offline and requires the exact group acknowledgement.'
    }
    if ($Action -ne 'ReviewPackage' -and $PreviousPackageHash) { throw 'PreviousPackageHash is only for explicit ReviewPackage.' }
    Open-State $target -Initialize:($Action -eq 'Init') -PreviousPackageHash $PreviousPackageHash
    if ($Action -eq 'ReviewPackage') {
        Review-Package $Gate $PreviousPackageHash $Acknowledgement
        return
    }
    if ($Action -in @('ScaleTwo','ObserveScale')) { throw 'Two-worker experiments are excluded from the approved proof. No cloud call dispatched.' }
    if ($Action -eq 'Init') {
        Write-Host "Offline manifest initialized; run $($script:State.runId). No cloud operation/approval."
        return
    }
    if ($Action -eq 'Approve') {
        Assert-Stage $Gate -Mutation
        if ($Acknowledgement -cne $target.resourceGroup -or $CostAcknowledgement -cne 'USD10/24h-reviewed') {
            throw 'Approve requires exact group and USD10/24h-reviewed. This is a review ceiling, not a hard billing cap.'
        }
        $script:State.approvals[[string]$Gate] = @{
            utc = [DateTime]::UtcNow.ToString('o'); packageHash = $script:State.packageHash
            review = 'USD10/24h-reviewed'; expiresUtc = [DateTime]::UtcNow.AddHours(24).ToString('o')
        }
        Save-State
        Write-Host "Gate $Gate execution acknowledgement recorded; no cloud action dispatched."
        return
    }
    if ($Action -eq 'Accept') {
        Assert-Stage $Gate
        Accept-Gate $Gate $EvidenceFile $Acknowledgement
        return
    }
    if ($Action -eq 'HumanReserve') {
        Assert-Stage $Gate
        if ($Acknowledgement -cne $target.resourceGroup) { throw 'Explicit group acknowledgement required to reserve shared human allowance.' }
        $limits = @{ api = 80; signin = 12; refresh = 8; delay = 4 }
        $key = if ($Kind -eq 'api') { 'human' } else { $Kind }
        if ($script:State.counters[$key] + $Count -gt $limits[$Kind]) { throw 'Shared allowance exhausted.' }
        if ($Kind -eq 'delay' -and $script:State.counters.human + $Count -gt 80) { throw 'Human API allowance exhausted.' }
        $script:State.counters[$key] += $Count
        if ($Kind -eq 'delay') { $script:State.counters.human += $Count }
        Save-State
        Write-Host "Reserved $Count $Kind before dispatch. Failed/cancelled reservations are not refunded."
        return
    }
    $mutation = $Action -notin @('Preflight','Preview','Readback','Verify','PreviewTeardown','ObserveScale')
    $cleanup = $Action -in @('PreviewTeardown','Teardown','DirectoryCleanup')
    if (($Action -in @('ConfigureEntra','InviteGuest') -and $Gate -ne 2) -or
        ($Action -in @('Finalize','ScaleTwo','ScaleOne','ObserveScale') -and $Gate -ne 3) -or
        ($Action -eq 'Publish' -and $Gate -eq 2)) { throw 'Action is not available in this gate. No cloud call dispatched.' }
    if (-not $cleanup) {
        # Restart/removal/scale are explicit tests of current stage, never reapply an earlier gate.
        Assert-Stage $Gate -Mutation:($mutation -and $Action -notin @('Restart','RemoveGuestAssignment','RestoreGuestAssignment','ScaleOne'))
    }
    Assert-Cloud -Cloud $Cloud.IsPresent -Apply $Apply.IsPresent -Mutation $mutation -Gate $Gate -Acknowledgement $Acknowledgement
    if ([DateTime]::UtcNow -gt (ConvertTo-ProofUtc $script:State.approvals[[string]$Gate].expiresUtc) -and -not $cleanup) {
        throw '24-hour retention/execution review expired. Trigger Approve again after review; no implicit extension.'
    }
    if ($Action -in @('Preview','Apply','ConfigureEntra','InviteGuest','Publish','Finalize')) {
        if (-not @($script:State.operations | Where-Object { $_.gate -eq $Gate -and $_.action -eq 'Preflight' -and $_.status -eq 'succeeded' }).Count) {
            throw 'Explicit successful current-gate Preflight is required before mutations/preview/publishing.'
        }
    }
    if ($Action -in @('Publish','Restart','Readback','Verify','Finalize','ScaleTwo','ScaleOne','ObserveScale')) {
        if (-not @($script:State.operations | Where-Object { $_.gate -eq $Gate -and $_.action -eq 'Apply' -and $_.status -eq 'succeeded' }).Count) {
            throw 'Current gate must be explicitly applied before this operation.'
        }
    }
    if ($FunctionsOnly -and (-not $script:State.ContainsKey('finalized') -or -not $script:State.finalized)) {
        throw 'Functions-only repair requires the existing finalized gate3 gateway.'
    }
    if ($Action -eq 'Finalize' -and -not @($script:State.operations | Where-Object { $_.gate -eq 3 -and $_.action -eq 'Publish' -and $_.status -eq 'succeeded' }).Count) {
        throw 'Explicit successful static publishing required before callback/ingress finalization.'
    }
    $publisher = $null
    if ($Gate -eq 3 -and -not $FunctionsOnly -and $Action -in @('Preflight','Preview','Apply','Publish','Finalize')) {
        $publisher = Get-GatewayPublisherPrerequisite $Action
    }
    if ($Action -eq 'Readback' -and $FunctionsHostVersion) { Assert-FunctionsHostVersion $FunctionsHostVersion }
    Assert-Account
    Assert-OwnedInventory
    $script:OperationClock = [Diagnostics.Stopwatch]::StartNew()
    Add-Operation $Gate $operationName 'started'
    switch ($Action) {
        Preflight { Invoke-Preflight $Gate $publisher }
        Preview { Invoke-Deployment $Gate }
        Apply {
            if (-not $script:State.previews.ContainsKey([string]$Gate) -or
                [DateTime]::UtcNow - (ConvertTo-ProofUtc $script:State.previews[[string]$Gate].utc) -gt [TimeSpan]::FromMinutes(30)) {
                throw 'Fresh explicit Preview required before any Apply configuration mutation.'
            }
            if ($Gate -eq 2) {
                $null = Assert-DirectoryOwned
                Update-AppSettings @{ OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID = $script:State.outputs.authClientId }
            }
            Invoke-Deployment $Gate -Deploy
        }
        ConfigureEntra {
            if ($Gate -ne 2) { throw 'ConfigureEntra is a gate2 action only.' }
            Initialize-Directory
        }
        InviteGuest {
            if ($Gate -ne 2 -or -not $GuestEmail -or $GuestEmail -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$' -or $GuestEmail -match '(?i)emma') {
                throw 'Explicit developer-controlled non-Emma guest email required for gate2 invitation.'
            }
            $guest = Invoke-Rest GET "https://graph.microsoft.com/v1.0/users/$($target.guestUserId)?`$select=id,userType" $null
            if ($guest.id -ne $target.guestUserId -or $guest.userType -ne 'Guest') {
                throw 'Invitation only resends/redempts the explicitly confirmed existing guest ID; create/confirm a new guest separately before Init.'
            }
            $invitation = Invoke-Rest POST 'https://graph.microsoft.com/v1.0/invitations' @{
                invitedUserEmailAddress = $GuestEmail; invitedUser = @{ id = $target.guestUserId }
                inviteRedirectUrl = "https://$($script:State.outputs.appHost)/"; sendInvitationMessage = $true
                resetRedemption = $true
            }
            if ($invitation.invitedUser.id -ne $target.guestUserId) { throw 'Invitation identity differs from confirmed guest. Preserve object and stop.' }
            $invitation = $null
        }
        Publish {
            if ($Gate -eq 1 -or $FunctionsOnly) { Publish-Functions }
            elseif ($Gate -eq 3) { Publish-Static }
            else { throw 'Gate2 does not change/publish runtime code. Restart and prove existing fixture.' }
        }
        Restart {
            $null = Invoke-Rest POST (Get-ArmUrl "$($script:State.outputs.appId)/restart") $null
        }
        Readback { Read-EffectiveSettings $Gate $FunctionsHostVersion | ConvertTo-Json -Compress | Write-Host }
        Verify { Verify-Gate $Gate }
        Finalize {
            if ($Gate -ne 3) { throw 'Finalize requires gate3.' }
            Set-FinalGateway
        }
        RemoveGuestAssignment {
            if ($Gate -lt 2) { throw 'Removal requires current auth stage.' }
            Remove-GuestAssignment
        }
        RestoreGuestAssignment {
            if ($Gate -lt 2) { throw 'Restoration requires current auth stage.' }
            $null = Assert-DirectoryOwned
            Assert-Users
            Set-ProofAssignment $target.guestUserId
        }
        ScaleTwo {
            if ($Gate -ne 3 -or -not $script:State.ContainsKey('finalized')) { throw 'Temporary max2 requires finalized gate3.' }
            Set-Scale 2
        }
        ScaleOne { if ($Gate -ne 3) { throw 'Scale restore requires gate3.' }; Set-Scale 1 }
        ObserveScale {
            if ($Gate -ne 3 -or -not $script:State.ContainsKey('scaleMaximum') -or $script:State.scaleMaximum -ne 2) { throw 'Explicit temporary max2 required first.' }
            Write-Host 'Use two separately reserved Delay buttons in two approved profiles, started together (at most two in flight).'
            Write-Host 'Record only distinct hashed instance markers, duration/status, and original expiry; no cookie export. Restore with ScaleOne.'
            Write-Host 'No observed distinct markers means scale-out is UNPROVEN, not success.'
        }
        PreviewTeardown {
            Write-Host "Exact group: $($target.resourceGroup). Owned resources:"
            $script:State.ownedIds | ForEach-Object { Write-Host $_ }
            if ($script:State.directory.ContainsKey('applicationId') -and -not $script:State.directory.ContainsKey('cleaned')) {
                $null = Get-ProofDirectoryInventory
                Write-Host "Directory: application $($script:State.directory.applicationId); service principal/FIC/assignments from manifest only."
            }
            Write-Host 'Existing/invited guest objects, all dev/Foundry resources and archived data are preserved.'
            $script:State.teardownPreview = @{
                utc = [DateTime]::UtcNow.ToString('o'); inventory = @($script:State.ownedIds)
            }
            Save-State
        }
        Teardown {
            Assert-TeardownPreview
            # Group delete only after exact full live inventory ownership check;
            # no prefix/subscription deletes, no adoption.
            if ($script:State.ContainsKey('teardownRequested')) { throw 'Deletion already requested. Trigger PreviewTeardown to read actual completion.' }
            $null = Invoke-Az @('group','delete','--name',$target.resourceGroup,'--yes','--no-wait')
            $script:State.teardownRequested = [DateTime]::UtcNow.ToString('o')
            Save-State
            Write-Host 'Deletion requested, not declared complete. Re-run explicit PreviewTeardown for cloud readback.'
        }
        DirectoryCleanup {
            Assert-TeardownPreview
            Clear-ProofDirectory
        }
    }
    Add-Operation $Gate $operationName 'succeeded'
} catch {
    if (Get-Variable State -Scope Script -ErrorAction SilentlyContinue) {
        Add-Operation $Gate $operationName 'failed'
    }
    throw
} finally {
    if (Get-Variable StateLock -Scope Script -ErrorAction SilentlyContinue) { $script:StateLock.Dispose() }
    if (Get-Variable OperationClock -Scope Script -ErrorAction SilentlyContinue) { Remove-Variable OperationClock -Scope Script }
}
