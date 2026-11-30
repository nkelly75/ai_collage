$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\Common.ps1')
. (Join-Path $PSScriptRoot '..\Directory.ps1')
. (Join-Path $PSScriptRoot '..\Hosting.ps1')
$script:checks = 0
function Check { param([bool]$Value,[string]$Message); if (-not $Value) { throw $Message }; $script:checks++ }
function Reject { param([scriptblock]$Work); $failed = $false; try { & $Work } catch { $failed = $true }; Check $failed 'Expected explicit rejection.' }
function Save-State {}
$script:Target = @{
    subscriptionId = '11111111-1111-1111-1111-111111111111'; tenantId = '22222222-2222-2222-2222-222222222222'
    resourceGroup = 'ai-collage-proof-020a-abcdef123456'; slug = 'abcdef123456'
}
$script:State = @{ runId = 'offline-run'; packageHash = 'offline-hash'; directory = @{}; outputs = @{}; ownedIds = @(); allOwnedIds = @() }
$script:deletes = @()
$script:ficInventory = @()
$script:assignmentInventory = @()
$script:spInventory = @()
$app = @{
    id = '33333333-3333-3333-3333-333333333333'; appId = '44444444-4444-4444-4444-444444444444'
    displayName = 'p020a-abcdef123456-auth'; description = '020a:offline-run'; signInAudience = 'AzureADMyOrg'
    passwordCredentials = @(); keyCredentials = @()
}
$sp = @{ id = '55555555-5555-5555-5555-555555555555'; appId = $app.appId; appRoleAssignmentRequired = $true }
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    if ($Method -eq 'DELETE') { $script:deletes += $Url; return @{} }
    if ($Url.Contains('/federatedIdentityCredentials')) { return @{ value = $script:ficInventory } }
    if ($Url.Contains('/appRoleAssignedTo')) { return @{ value = $script:assignmentInventory } }
    if ($Url.Contains('/servicePrincipals?')) { return @{ value = $script:spInventory } }
    if ($Url.EndsWith("/servicePrincipals/$($sp.id)")) { return $sp }
    if ($Url.EndsWith("/applications/$($app.id)")) { return $app }
    throw "Unexpected MOCK directory read: $Url"
}
foreach ($withSp in @($false,$true)) {
    $script:deletes = @()
    $script:State.directory = @{ applicationId = $app.id; clientId = $app.appId }
    $script:spInventory = @()
    if ($withSp) {
        $script:State.directory.servicePrincipalId = $sp.id
        $script:spInventory = @($sp)
    }
    Clear-ProofDirectory
    Check ($script:State.directory.cleaned -eq $true) 'Partial directory cleanup failed.'
    Check ($script:deletes.Count -eq $(if ($withSp) { 2 } else { 1 })) 'Cleanup deleted an uncreated object.'
    Check ($script:deletes[-1].EndsWith("/applications/$($app.id)")) 'Cleanup must end with exact owned application.'
    Check (@($script:deletes | Where-Object { $_.Contains('/users/') -or $_.Contains('/federatedIdentityCredentials/') }).Count -eq 0) 'Partial cleanup touched guest/uncreated FIC.'
}
foreach ($unexpected in @('fic','assignment','sp')) {
    $script:deletes = @()
    $script:State.directory = @{ applicationId = $app.id; clientId = $app.appId; servicePrincipalId = $sp.id; assignments = @{} }
    $script:spInventory = @($sp)
    $script:ficInventory = @()
    $script:assignmentInventory = @()
    switch ($unexpected) {
        fic { $script:ficInventory = @(@{ id = 'unmanifested-fic' }) }
        assignment { $script:assignmentInventory = @(@{ id = 'unmanifested-assignment'; principalId = 'guest'; resourceId = $sp.id }) }
        sp { $script:spInventory = @($sp,@{ id = 'unmanifested-sp'; appId = $app.appId }) }
    }
    Reject { Clear-ProofDirectory }
    Check ($script:deletes.Count -eq 0) "Unexpected $unexpected must stop all deletes, not be adopted."
}
foreach ($unexpected in @('fic','sp')) {
    $script:deletes = @()
    $script:State.directory = @{ applicationId = $app.id; clientId = $app.appId }
    $script:spInventory = @()
    $script:ficInventory = @()
    if ($unexpected -eq 'sp') { $script:spInventory = @($sp) }
    if ($unexpected -eq 'fic') { $script:ficInventory = @(@{ id = 'unmanifested-fic' }) }
    Reject { Clear-ProofDirectory }
    Check ($script:deletes.Count -eq 0) 'Unexpected objects must also prevent app-only cleanup.'
}

$base = "/subscriptions/$($script:Target.subscriptionId)/resourceGroups/$($script:Target.resourceGroup)"
$siteId = "$base/providers/Microsoft.Web/sites/p020a-abcdef123456-func"
$authId = "$siteId/config/authsettingsV2"
$script:State.ownedIds = @($siteId)
$script:State.allOwnedIds = @($siteId,$authId)
$preview = Get-PreviewInventory 2 @(
    @{ resourceId = $siteId; changeType = 'Ignore' },
    @{ resourceId = $authId; changeType = 'Modify' }
)
Check ($preview.ignoredOwnedIds.Count -eq 1 -and $preview.ignoredOwnedIds[0] -eq $siteId) 'Owned omitted parent must be reported distinctly.'
Check ($preview.allIds.Count -eq 1 -and $preview.allIds[0] -eq $authId) 'Ignore must not expand/adopt inventory.'
Reject { Get-PreviewInventory 2 @(@{ resourceId = $authId; changeType = 'Ignore' }) }
Reject { Get-PreviewInventory 2 @(@{ resourceId = $siteId; changeType = 'Ignore' }) }
Reject { Get-PreviewInventory 2 @(@{ resourceId = "$siteId/config/unfamiliar"; changeType = 'Ignore' }, @{ resourceId = $authId; changeType = 'Modify' }) }
Reject { Get-PreviewInventory 2 @(@{ resourceId = "$base/providers/Microsoft.Web/sites/p020a-abcdef123456-unrelated"; changeType = 'Ignore' }, @{ resourceId = $authId; changeType = 'Modify' }) }
Reject { Get-PreviewInventory 1 @(@{ resourceId = $siteId; changeType = 'Ignore' }) }
Reject { Get-PreviewInventory 2 @(@{ resourceId = "$siteId/config/unfamiliar"; changeType = 'Modify' }, @{ resourceId = $authId; changeType = 'Modify' }) }
$gatewayIds = @(Get-DeclaredGateResourceIds 3)
$gatewayChanges = @(foreach ($id in $gatewayIds) { @{ resourceId = $id; changeType = 'Create' } })
$gatewayPreview = Get-PreviewInventory 3 (@(@{ resourceId = $siteId; changeType = 'Ignore' }) + $gatewayChanges)
Check ($gatewayPreview.allIds.Count -eq 12 -and $gatewayPreview.ignoredOwnedIds.Count -eq 1) 'Gateway preview must fully expand its concrete inventory without adopting ignored parents.'
Reject { Get-PreviewInventory 3 $gatewayChanges[1..($gatewayChanges.Count-1)] }
$script:State.allOwnedIds += $gatewayIds
Reject { Get-PreviewInventory 3 (@(@{ resourceId = $gatewayIds[0]; changeType = 'Ignore' }) + $gatewayChanges[1..($gatewayChanges.Count-1)]) }
Reject { Get-PreviewInventory 3 (@(@{ resourceId = "$siteId/config/unfamiliar"; changeType = 'Ignore' }) + $gatewayChanges) }

# Missing publisher checks happen locally before any account/inventory reads.
$script:externalCalls = 0
function Invoke-Az { param([string[]]$Arguments); $script:externalCalls++; throw 'No cloud call expected.' }
$assertPublisher = ${function:Assert-PublishingClient}
function Assert-PublishingClient { throw 'OFFLINE missing local CLI.' }
Reject { Get-GatewayPublisherPrerequisite 'Preflight' }
Reject { Get-GatewayPublisherPrerequisite 'Apply' }
Reject { Invoke-Preflight 3 }
Check ($script:externalCalls -eq 0) 'Missing publisher must fail before cloud discovery.'
Set-Item Function:\Assert-PublishingClient $assertPublisher
$review = Get-GatewayPublisherPrerequisite 'Preflight'
Check ($review.path.StartsWith($script:PackageRoot) -and $review.version -match '^\d+\.\d+\.\d+$') 'Preflight must require the proof-local pinned CLI.'
$script:State.publisherPreflight = $review.Clone()
$script:State.publisherPreflight.runId = $script:State.runId
$script:State.publisherPreflight.packageHash = $script:State.packageHash
$appliedReview = Get-GatewayPublisherPrerequisite 'Apply'
Check ($appliedReview.sha256 -eq $review.sha256) 'Apply must require the exact reviewed publisher.'
$script:State.publisherPreflight.sha256 = '0' * 64
Reject { Get-GatewayPublisherPrerequisite 'Apply' }
Check ($script:externalCalls -eq 0) 'Publisher revalidation must remain local.'

$hostSource = Get-Content -LiteralPath (Join-Path $PSScriptRoot '..\bicep\host.bicep') -Raw
Check ($hostSource -notmatch 'FUNCTIONS_EXTENSION_VERSION|ftpsState') 'Flex deprecated/platform-managed properties must not be authored.'
Reject { Assert-FunctionsHostVersion '3.100.0.0' }
Assert-FunctionsHostVersion '4.1048.400.0'
Reject { Assert-FunctionsHostVersion '~4' }
Reject { Assert-FunctionsHostVersion '' }

# ARM's whole-module outputs object retains each output's type/value envelope.
function Get-Parameters { param([int]$Gate); return @{} }
function Compile-Template { param([string]$Name,[hashtable]$Parameters); return @{ template = 'offline.template'; parameters = 'offline.parameters' } }
function Invoke-Az { param([string[]]$Arguments); return @{} }
function Wait-ProofDeployment {
    param([string]$Scope,[string]$Name)
    return @{ properties = @{ outputs = @{ proofOutputs = @{ type = 'Object'; value = @{
        appId = @{ type = 'String'; value = $siteId }
        appHost = @{ type = 'String'; value = 'p020a-abcdef123456-func.azurewebsites.net' }
        ownedIds = @{ type = 'Array'; value = @($siteId) }
    } } } } }
}
$script:State.previews = @{ '1' = @{
    utc = [DateTime]::UtcNow.ToString('o'); hash = $script:State.packageHash
    topIds = @($siteId); allIds = @($siteId)
} }
Invoke-Deployment 1 -Deploy
Check ($script:State.outputs.appId -is [string] -and $script:State.outputs.appId -eq $siteId) 'Nested module appId must be unwrapped before boundary validation.'
Check ($script:State.outputs.appHost -eq 'p020a-abcdef123456-func.azurewebsites.net') 'Nested module hostname must be unwrapped before fixture dispatch.'
Check (-not $script:State.outputs.ContainsKey('ownedIds') -and (Get-ArmUrl $script:State.outputs.appId).Contains($siteId)) 'Typed output decoding must preserve separate ownership inventory and permit scoped readback.'

function Wait-ProofDeployment {
    param([string]$Scope,[string]$Name)
    return @{ properties = @{ provisioningState = 'Succeeded' } }
}
$script:State.previews = @{ '2' = @{
    utc = [DateTime]::UtcNow.ToString('o'); hash = $script:State.packageHash
    topIds = @(); allIds = @($authId)
} }
$hostingOutputs = $script:State.outputs.Clone()
Invoke-Deployment 2 -Deploy
Check ($script:State.stage -eq 2) 'Successful auth-only deployment without outputs must advance gate 2.'
Check (-not $script:State.previews.ContainsKey('2')) 'Successful auth-only deployment must consume its preview.'
Check ($script:State.outputs.Count -eq $hostingOutputs.Count -and
    $script:State.outputs.appId -eq $hostingOutputs.appId -and
    $script:State.outputs.appHost -eq $hostingOutputs.appHost) 'Auth-only deployment must preserve hosting outputs.'
$script:State.previews['1'] = @{
    utc = [DateTime]::UtcNow.ToString('o'); hash = $script:State.packageHash
    topIds = @($siteId); allIds = @($siteId)
}
Reject { Invoke-Deployment 1 -Deploy }

# Full effective readback with no deprecated app setting or FTP site property.
$script:Target.operatorIpv4 = '8.8.8.8/32'
$hostIdentityId = "$base/providers/Microsoft.ManagedIdentity/userAssignedIdentities/p020a-abcdef123456-host"
$script:State.outputs = @{
    appId = $siteId; storageId = "$base/providers/Microsoft.Storage/storageAccounts/p020a1234567890123"
    hostIdentityId = $hostIdentityId; hostClientId = 'host-client'; authPrincipalId = 'auth-principal'
}
$runtimeSite = @{
    properties = @{ functionAppConfig = @{
        runtime = @{ name = 'python'; version = '3.12' }
        scaleAndConcurrency = @{ instanceMemoryMB = 512; maximumInstanceCount = 1; triggers = @{ http = @{ perInstanceConcurrency = 1 } }; alwaysReady = @() }
        deployment = @{ storage = @{ authentication = @{ type = 'UserAssignedIdentity'; userAssignedIdentityResourceId = $hostIdentityId } } }
    } }
    identity = @{ userAssignedIdentities = @{ $hostIdentityId.Replace('/resourceGroups/', '/resourcegroups/') = @{ principalId = 'host-principal' } } }
}
$runtimeSite = ($runtimeSite | ConvertTo-Json -Depth 20) | ConvertFrom-Json -AsHashtable
$runtimeConfig = @{ properties = @{
    scmIpSecurityRestrictionsUseMain = $false; scmIpSecurityRestrictionsDefaultAction = 'Deny'
    scmIpSecurityRestrictions = @(@{ ipAddress = $script:Target.operatorIpv4; action = 'Allow' }, @{ ipAddress = 'Any'; action = 'Deny'; priority = [int]::MaxValue })
    ipSecurityRestrictionsDefaultAction = 'Deny'; ipSecurityRestrictions = @(@{ ipAddress = $script:Target.operatorIpv4; action = 'Allow' }, @{ ipAddress = 'Any'; action = 'Deny'; priority = [int]::MaxValue })
} }
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    $script:externalCalls++
    if ($Url.Contains('/config/appsettings/list')) { return @{ properties = @{
        AzureWebJobsStorage__credential = 'managedidentity'; AzureWebJobsStorage__clientId = 'host-client'
        OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID = 'auth-client'
    } } }
    if ($Url.Contains('/config/authsettingsV2')) { return $runtimeAuth }
    if ($Url.Contains('/config/web')) { return $runtimeConfig }
    if ($Url.Contains('/basicPublishingCredentialsPolicies/')) { return @{ properties = @{ allow = $false } } }
    if ($Url.Contains('/storageAccounts/')) { return @{ properties = @{ allowSharedKeyAccess = $false; allowBlobPublicAccess = $false } } }
    if ($Url.Contains('/sites/p020a-abcdef123456-func?')) { return $runtimeSite }
    throw "Unexpected MOCK readback: $Url"
}
function Invoke-Az {
    param([string[]]$Arguments)
    $script:externalCalls++
    if ($Arguments[5] -eq 'host-principal') {
        return @{ scope = $script:State.outputs.storageId; roleDefinitionId = '/roles/b7e6dc6d-f1e8-4753-8033-0f276bb0955b' }
    }
    if ($Arguments[5] -eq 'auth-principal') { return @() }
    throw 'Unexpected MOCK role readback.'
}
function Add-Operation { param([int]$Gate,[string]$Action,[string]$Status,[object]$Details) }
$pending = Read-EffectiveSettings 1
Check ($pending.functionsHostVersion -eq 'pending-user-host-metadata' -and -not $script:State.ContainsKey('hostRuntimeEvidence')) 'Missing observed host metadata must remain pending, not a missing-setting failure or fallback.'
$observed = Read-EffectiveSettings 1 '4.1048.400.0'
Check ($observed.functionsHostVersion -eq '4.1048.400.0' -and $script:State.hostRuntimeEvidence.source -eq 'user-reviewed-host-metadata') 'Actual user-reviewed host version not recorded.'
$script:externalCalls = 0
Reject { Read-EffectiveSettings 1 '3.100.0.0' }
Check ($script:externalCalls -eq 0) 'Invalid host metadata must fail locally before readback.'
$runtimeConfig.properties.ipSecurityRestrictions += @{ ipAddress = '8.8.4.4/32'; action = 'Allow' }
Reject { Read-EffectiveSettings 1 }

$runtimeConfig.properties.ipSecurityRestrictions = $runtimeConfig.properties.ipSecurityRestrictions[0..1]
$script:Target.mainUserId = 'main-user'
$script:Target.guestUserId = 'guest-user'
$script:State.outputs.authClientId = 'auth-client'
$runtimeAuth = @{ properties = @{
    platform = @{ enabled = $true }
    globalValidation = @{ requireAuthentication = $true; unauthenticatedClientAction = 'Return401'; excludedPaths = @() }
    login = @{
        cookieExpiration = @{ convention = 'FixedTime'; timeToExpiration = '00:05:00' }
        tokenStore = @{ tokenRefreshExtensionHours = 0; enabled = $false }
    }
    identityProviders = @{ azureActiveDirectory = @{
        registration = @{
            clientSecretSettingName = 'OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID'
            openIdIssuer = "https://login.microsoftonline.com/$($script:Target.tenantId)/v2.0"
        }
        validation = @{ defaultAuthorizationPolicy = @{ allowedPrincipals = @{ identities = @('main-user','guest-user') } } }
        login = @{ loginParameters = @('scope=openid profile email') }
    } }
} }
$app.web = @{ implicitGrantSettings = @{ enableIdTokenIssuance = $true; enableAccessTokenIssuance = $false } }
function Assert-DirectoryOwned { return $app }
$null = Read-EffectiveSettings 2
Check $true 'Correct ID-token-only registration settings must permit gate 2 readback.'
$app.web.implicitGrantSettings.enableIdTokenIssuance = $false
Reject { Read-EffectiveSettings 2 }
$app.web.implicitGrantSettings.enableIdTokenIssuance = $true
$app.web.implicitGrantSettings.enableAccessTokenIssuance = $true
Reject { Read-EffectiveSettings 2 }
$app.web.implicitGrantSettings.enableAccessTokenIssuance = $false

function Assert-Users {}
function Set-ProofAssignment { param([string]$UserId) }
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    if ($Method -eq 'GET' -and $Url.Contains('/applications?')) { return @{ value = @() } }
    if ($Method -eq 'POST' -and $Url -eq 'https://graph.microsoft.com/v1.0/applications') {
        $script:createdWeb = $Body.web
        return $app
    }
    if ($Method -eq 'POST' -and $Url -eq 'https://graph.microsoft.com/v1.0/servicePrincipals') { return $sp }
    if ($Method -eq 'POST' -and $Url.Contains('/federatedIdentityCredentials')) { return @{ id = 'created-fic' } }
    if ($Method -eq 'PATCH' -and $Url.Contains('graph.microsoft.com/v1.0/applications/')) {
        $script:patchedWeb = $Body.web
        return @{}
    }
    if ($Method -eq 'PATCH' -and $Url.Contains('/sites/')) { return @{} }
    throw "Unexpected MOCK hybrid-flow operation: $Method $Url"
}
$script:State.directory = @{}
$script:State.outputs.appHost = 'proof.invalid'
Initialize-Directory
Check ($script:createdWeb.implicitGrantSettings.enableIdTokenIssuance -eq $true -and
    $script:createdWeb.implicitGrantSettings.enableAccessTokenIssuance -eq $false -and
    $script:createdWeb.redirectUris[0] -eq 'https://proof.invalid/.auth/login/aad/callback') 'New direct registration must allow hybrid ID tokens, not implicit access tokens.'
function Update-AppSettings { param([hashtable]$Updates) }
function Invoke-Az { param([string[]]$Arguments); return @{} }
$script:State.outputs.gatewayHost = 'gateway.invalid'
$script:State.outputs.frontDoorId = 'offline-frontdoor'
Set-FinalGateway
Check ($script:patchedWeb.implicitGrantSettings.enableIdTokenIssuance -eq $true -and
    $script:patchedWeb.implicitGrantSettings.enableAccessTokenIssuance -eq $false -and
    $script:patchedWeb.redirectUris.Count -eq 1 -and
    $script:patchedWeb.redirectUris[0] -eq 'https://gateway.invalid/.auth/login/aad/callback') 'Gateway callback replacement must retain hybrid ID-token issuance.'
# Run the entry point with its imported boundaries mocked, retaining real guards.
$entrySource = [IO.File]::ReadAllText((Join-Path $script:PackageRoot 'proof.ps1'))
$entry = [scriptblock]::Create(($entrySource -replace '(?m)^\. \(Join-Path \$PSScriptRoot ''[^'']+''\)\r?\n', ''))
$script:State = @{
    stage = 3; accepted = @{ '2' = @{} }; finalized = $true
    approvals = @{ '3' = @{ expiresUtc = [DateTime]::UtcNow.AddHours(1).ToString('o') } }
    operations = @(
        @{ gate = 3; action = 'Preflight'; status = 'succeeded' },
        @{ gate = 3; action = 'Apply'; status = 'succeeded' }
    )
}
$script:repairPublishes = 0
$script:externalCalls = 0
function Read-Target { param([string]$Path); return $script:Target }
function Open-State { param([hashtable]$Target, [switch]$Initialize, [string]$PreviousPackageHash) }
function Assert-Account { $script:externalCalls++ }
function Assert-OwnedInventory { $script:externalCalls++ }
function Publish-Functions { $script:repairPublishes++ }
function Publish-Static { throw 'Static publishing must not run for a Functions-only repair.' }
function Get-GatewayPublisherPrerequisite { throw 'No SWA tooling or token is needed for a Functions-only repair.' }
function Add-Operation {
    param([int]$Gate,[string]$Action,[string]$Status,[object]$Details)
    $script:State.operations += @{ gate = $Gate; action = $Action; status = $Status }
}
$repairArgs = @{
    Action = 'Publish'; Gate = 3; TargetFile = 'C:\offline-target.json'
    FunctionsOnly = $true; Acknowledgement = $script:Target.resourceGroup
}
Reject { & $entry @repairArgs -Apply }
Reject { & $entry @repairArgs -Cloud }
$script:State.finalized = $false
Reject { & $entry @repairArgs -Cloud -Apply }
$script:State.finalized = $true
$script:State.accepted['3'] = @{}
Reject { & $entry @repairArgs -Cloud -Apply }
$script:State.accepted.Remove('3')
Check ($script:repairPublishes -eq 0 -and $script:externalCalls -eq 0) 'Repair guards must reject before any publishing/account/inventory boundary.'
& $entry @repairArgs -Cloud -Apply
Check ($script:repairPublishes -eq 1 -and $script:externalCalls -eq 2) 'Finalized gate3 repair must check account/ownership and publish only Functions once.'
Check ($script:State.operations[-1].action -eq 'PublishFunctionsRepair' -and
    $script:State.operations[-1].status -eq 'succeeded') 'Record the repair distinctly from static publishing.'
foreach ($invalid in @(@{ Action = 'Publish'; Gate = 1 }, @{ Action = 'Finalize'; Gate = 3 })) {
    $failure = $null
    try { & $entry @invalid -FunctionsOnly } catch { $failure = $_.Exception.Message }
    Check ($failure -eq 'FunctionsOnly is only for an explicitly reviewed gate3 Publish repair.') 'FunctionsOnly must reject other actions/gates explicitly.'
}
Write-Host "Offline lifecycle regressions: $checks passed; only mocked cloud calls."
