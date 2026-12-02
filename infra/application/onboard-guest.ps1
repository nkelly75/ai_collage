#requires -Version 7.4
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)][string]$GuestUserId,
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$Apply
)
. (Join-Path $PSScriptRoot 'Common.ps1')
Assert-Id $GuestUserId 'GuestUserId'
if ($Apply -and -not $Cloud) { throw 'Apply requires Cloud and separate authorization.' }
$configPath = (Resolve-Path -LiteralPath $ConfigFile).Path
$originalConfig = [IO.File]::ReadAllText($configPath)
$config = Read-AppConfig $ConfigFile
if ($GuestUserId -eq $config.mainUserId) { throw 'Select an existing non-admin guest, not the main user.' }
foreach ($key in $config.directory.Keys) {
    if (-not $config.directory[$key]) { throw 'Existing production directory IDs are required; no bootstrap or invitation.' }
}
$desiredIds = @($config.mainUserId) + @($config.guestUserIds)
if ($GuestUserId -notin $desiredIds) { $desiredIds += $GuestUserId }
$previousIds = @($desiredIds | Where-Object { $_ -ne $GuestUserId })
Write-Host "Add guest $GuestUserId to enterprise-app assignment, Easy Auth and backend admission."
Write-Host 'Preserve existing users, sign-in permissions, session policy and all unrelated settings. Backend changes may recycle the worker.'
if (-not $Cloud) {
    Write-Host 'Offline plan only; no files or cloud state changed. With approval, use -Cloud to inspect, then -Cloud -Apply to confirm changes.'
    return
}

function Read-Pages([string]$Url) {
    $items = @()
    for ($page = 0; $page -lt 20; $page++) {
        $result = Invoke-AppRest $config GET $Url
        $items += @($result.value)
        $Url = $result['@odata.nextLink']
        if (-not $Url) { return $items }
    }
    throw 'Directory pagination exceeded 20 pages; inspect before retrying.'
}
function Same-Json($Left, $Right) {
    [System.Text.Json.Nodes.JsonNode]::DeepEquals(
        [System.Text.Json.Nodes.JsonNode]::Parse(($Left | ConvertTo-Json -Depth 40 -Compress)),
        [System.Text.Json.Nodes.JsonNode]::Parse(($Right | ConvertTo-Json -Depth 40 -Compress)))
}
function Assert-Admission($Ids, [string]$Label) {
    $actual = @($Ids | Sort-Object)
    if (($actual -join ',') -cne (($previousIds | Sort-Object) -join ',') -and
        ($actual -join ',') -cne (($desiredIds | Sort-Object) -join ',')) {
        throw "Unexpected $Label admission; no unrelated access will be added, removed or repaired."
    }
}

Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$graph = 'https://graph.microsoft.com/v1.0'
$guest = Invoke-AppRest $config GET "$graph/users/${GuestUserId}?`$select=id,userType,accountEnabled"
$roles = @(Read-Pages "$graph/users/$GuestUserId/transitiveMemberOf/microsoft.graph.directoryRole?`$select=id")
if ($guest.id -cne $GuestUserId -or $guest.userType -ne 'Guest' -or
    -not $guest.accountEnabled -or $roles.Count) { throw 'An existing enabled non-admin Guest in the configured tenant is required.' }
$spUrl = "$graph/servicePrincipals/$($config.directory.servicePrincipalId)"
$sp = Invoke-AppRest $config GET $spUrl
if ($sp.id -cne $config.directory.servicePrincipalId -or $sp.appId -cne $config.directory.clientId -or
    $sp.appRoleAssignmentRequired -ne $true) { throw 'Unexpected enterprise application; preserve and stop.' }
$assignments = @(Read-Pages "$spUrl/appRoleAssignedTo")
$defaultRole = '00000000-0000-0000-0000-000000000000'
if (@($assignments | Where-Object { $_.appRoleId -cne $defaultRole }).Count) {
    throw 'Unexpected app role; no role or registration changes performed.'
}
Assert-Admission @($assignments | ForEach-Object { $_.principalId }) 'enterprise-app'
$authUrl = "https://management.azure.com$($outputs.appId)/config/authsettingsV2?api-version=2022-03-01"
$settingsUrl = "https://management.azure.com$($outputs.appId)/config/appsettings"
$auth = (Invoke-AppRest $config GET $authUrl).properties
$settings = (Invoke-AppRest $config POST "$settingsUrl/list?api-version=2022-03-01" -Sensitive).properties
$aad = $auth.identityProviders.azureActiveDirectory
if ($auth.platform.enabled -ne $true -or $auth.globalValidation.requireAuthentication -ne $true -or
    $auth.globalValidation.unauthenticatedClientAction -cne 'Return401' -or
    $auth.login.cookieExpiration.convention -cne 'FixedTime' -or
    $auth.login.cookieExpiration.timeToExpiration -cne '08:00:00' -or
    $auth.login.tokenStore.enabled -ne $false -or $auth.login.tokenStore.tokenRefreshExtensionHours -ne 0 -or
    ($aad.login.loginParameters -join ' ') -cne 'scope=openid profile email' -or
    $aad.registration.clientId -cne $config.directory.clientId -or
    $aad.registration.openIdIssuer -cne "https://login.microsoftonline.com/$($config.tenantId)/v2.0" -or
    $settings.AI_COLLAGE_MODE -cne 'Hosted' -or $settings.AI_COLLAGE_TENANT_ID -cne $config.tenantId -or
    $settings.AI_COLLAGE_LIVE -cne $(if ($config.liveModelsEnabled) { '1' } else { '0' })) {
    throw 'Unexpected authentication/session policy or execution target; preserve and stop.'
}
Assert-Admission @($aad.validation.defaultAuthorizationPolicy.allowedPrincipals.identities) 'Easy Auth'
Assert-Admission @($settings.AI_COLLAGE_APPROVED_IDS -split ',') 'backend'
$newAuth = $auth | ConvertTo-Json -Depth 40 | ConvertFrom-Json -AsHashtable
$newAuth.identityProviders.azureActiveDirectory.validation.defaultAuthorizationPolicy.allowedPrincipals.identities = $desiredIds
$newSettings = @{} + $settings
$newSettings.AI_COLLAGE_APPROVED_IDS = $desiredIds -join ','
$addAssignment = @($assignments | Where-Object principalId -eq $GuestUserId).Count -eq 0
$changeAuth = -not (Same-Json $auth $newAuth)
$changeBackend = -not (Same-Json $settings $newSettings)
Write-Host "Preview: add assignment=$addAssignment; update Easy Auth identities=$changeAuth; update backend identities=$changeBackend."
Write-Host "Configured guests after success: $(@($desiredIds | Where-Object { $_ -ne $config.mainUserId }) -join ',')."
if (-not $Apply) { Write-Host 'Read-only preview complete. No config, permissions or application settings changed.'; return }
if (-not $PSCmdlet.ShouldProcess($GuestUserId, 'Add this guest at all three admission layers and save the guest list; backend update may recycle the worker')) { return }

try {
    if ([IO.File]::ReadAllText($configPath) -cne $originalConfig) { throw 'Configuration changed during preview.' }
    $currentAssignments = @(Read-Pages "$spUrl/appRoleAssignedTo")
    if (-not (Same-Json $assignments $currentAssignments)) { throw 'Assignments changed during preview.' }
    if ($addAssignment) {
        $null = Invoke-AppRest $config POST "$spUrl/appRoleAssignedTo" @{
            principalId = $GuestUserId; resourceId = $config.directory.servicePrincipalId; appRoleId = $defaultRole
        }
    }
    $currentAuth = (Invoke-AppRest $config GET $authUrl).properties
    if (-not (Same-Json $auth $currentAuth)) { throw 'Authentication configuration changed during preview.' }
    if ($changeAuth) { $null = Invoke-AppRest $config PUT $authUrl @{ properties = $newAuth } }
    $currentSettings = (Invoke-AppRest $config POST "$settingsUrl/list?api-version=2022-03-01" -Sensitive).properties
    if (-not (Same-Json $settings $currentSettings)) { throw 'Application settings changed during preview.' }
    if ($changeBackend) {
        $null = Invoke-AppRest $config PUT "$settingsUrl`?api-version=2022-03-01" @{ properties = $newSettings } -Sensitive
    }
    $finalAssignments = @(Read-Pages "$spUrl/appRoleAssignedTo")
    if (@($finalAssignments | Where-Object { $_.appRoleId -cne $defaultRole }).Count -or
        ((@($finalAssignments | ForEach-Object { $_.principalId } | Sort-Object)) -join ',') -cne
            (($desiredIds | Sort-Object) -join ',')) { throw 'Assignment readback differs.' }
    $finalAuth = (Invoke-AppRest $config GET $authUrl).properties
    $finalSettings = (Invoke-AppRest $config POST "$settingsUrl/list?api-version=2022-03-01" -Sensitive).properties
    if (-not (Same-Json $newAuth $finalAuth) -or -not (Same-Json $newSettings $finalSettings)) {
        throw 'Admission readback differs; unrelated settings must also be preserved.'
    }
    if ([IO.File]::ReadAllText($configPath) -cne $originalConfig) { throw 'Local configuration changed during apply.' }
    if ($GuestUserId -notin $config.guestUserIds) {
        $config.guestUserIds = @($config.guestUserIds) + $GuestUserId
        $temporary = "$configPath.$([guid]::NewGuid().ToString('N')).tmp"
        try {
            [IO.File]::WriteAllText($temporary, ($config | ConvertTo-Json -Depth 40) + [Environment]::NewLine)
            $null = Read-AppConfig $temporary
            if ([IO.File]::ReadAllText($configPath) -cne $originalConfig) { throw 'Local configuration changed; do not overwrite it.' }
            [IO.File]::Move($temporary, $configPath, $true)
        } finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary } }
    }
} catch {
    throw "Guest onboarding stopped: $($_.Exception.Message) Live access may be partial; inspect all three layers before an explicit rerun. No automatic retry or rollback."
}
Write-Host 'Guest admission read back and local guest list recorded. No consent, registration, capacity, storage roles or application packages changed.'
Write-Host 'Invitation redemption and the user-led browser check remain separate. Existing sessions/users are not revoked.'
