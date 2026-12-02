#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$GrantIdentityConsent,
    [switch]$RemoveGuestAssignment,
    [string]$GuestUserId
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
$approvedUserIds = @($config.mainUserId) + $config.guestUserIds
if ($RemoveGuestAssignment) {
    Assert-Id $GuestUserId 'GuestUserId'
    if ($GuestUserId -notin $config.guestUserIds) { throw 'GuestUserId must identify one configured guest.' }
} elseif ($GuestUserId) { throw 'GuestUserId is only used with RemoveGuestAssignment.' }
if (-not $Cloud) { throw 'Directory operations require explicit Cloud and separate authorization.' }
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$graph = 'https://graph.microsoft.com/v1.0'
$name = "$($config.namePrefix)-signin"
$description = "ai-collage:$($config.subscriptionId):$($config.resourceGroup)"

function Save-DirectoryIds {
    # Persist identifiers immediately, not only after the entire bootstrap succeeds.
    $path = (Resolve-Path -LiteralPath $ConfigFile).Path
    $temporary = "$path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        $config | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $temporary -Encoding utf8NoBOM
        [IO.File]::Move($temporary, $path, $true)
    } finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary } }
}
function Read-Pages([string]$Url) {
    $items = @()
    for ($pageNumber = 0; $pageNumber -lt 20; $pageNumber++) {
        $page = Invoke-AppRest $config GET $Url
        $items += @($page.value)
        $Url = $page['@odata.nextLink']
        if (-not $Url) { return $items }
    }
    throw 'Directory pagination did not terminate within 20 pages; inspect before retrying.'
}

$main = Invoke-AppRest $config GET "$graph/users/$($config.mainUserId)?`$select=id,accountEnabled"
if (-not $main.accountEnabled) { throw 'Existing enabled main account required.' }
foreach ($id in $config.guestUserIds) {
    $guest = Invoke-AppRest $config GET "$graph/users/${id}?`$select=id,userType,accountEnabled"
    $roles = @(Read-Pages "$graph/users/$id/transitiveMemberOf/microsoft.graph.directoryRole?`$select=id")
    if (-not $guest.accountEnabled -or $guest.userType -ne 'Guest' -or $roles.Count) {
        throw 'Existing enabled non-admin guests required; no invitation or role changes performed.'
    }
}
if ($GrantIdentityConsent) {
    Write-Host 'Includes organizational consent for this application only: openid profile email. User assignment remains required.'
}
if (-not $PSCmdlet.ShouldProcess($name, 'Configure permanent registration/assignments (and organizational identity consent if requested)')) { return }

if (-not $config.directory.applicationObjectId) {
    if ($RemoveGuestAssignment) { throw 'Cannot remove assignment before registration exists.' }
    $existing = @(Read-Pages "$graph/applications?`$filter=displayName eq '$name'")
    if ($existing.Count) { throw 'Registration with this name exists but no IDs are recorded. Review and explicitly record its IDs; no name-based adoption.' }
    $app = Invoke-AppRest $config POST "$graph/applications" @{
        displayName = $name; description = $description; signInAudience = 'AzureADMyOrg'
        web = @{
            redirectUris = @("https://$($outputs.gatewayHost)/.auth/login/aad/callback")
            implicitGrantSettings = @{ enableIdTokenIssuance = $true; enableAccessTokenIssuance = $false }
        }
        requiredResourceAccess = @()
    }
    $config.directory.applicationObjectId = $app.id
    $config.directory.clientId = $app.appId
    Write-Host "Created application object $($app.id), client $($app.appId)."
    Save-DirectoryIds
}
$appUrl = "$graph/applications/$($config.directory.applicationObjectId)"
$app = Invoke-AppRest $config GET $appUrl
if ($app.id -ne $config.directory.applicationObjectId -or $app.appId -ne $config.directory.clientId -or
    $app.description -cne $description -or $app.displayName -cne $name -or
    $app.signInAudience -ne 'AzureADMyOrg' -or @($app.passwordCredentials).Count -or @($app.keyCredentials).Count) {
    throw 'Recorded registration ownership/configuration mismatch; preserve and stop.'
}
if (-not $config.directory.servicePrincipalId) {
    $existing = @(Read-Pages "$graph/servicePrincipals?`$filter=appId eq '$($app.appId)'")
    if ($existing.Count) { throw 'Enterprise application exists without a recorded ID. Review and record the explicit ID before resuming.' }
    $sp = Invoke-AppRest $config POST "$graph/servicePrincipals" @{ appId = $app.appId; appRoleAssignmentRequired = $true }
    $config.directory.servicePrincipalId = $sp.id
    Write-Host "Created enterprise application $($sp.id)."
    Save-DirectoryIds
}
$spUrl = "$graph/servicePrincipals/$($config.directory.servicePrincipalId)"
$sp = Invoke-AppRest $config GET $spUrl
if ($sp.id -ne $config.directory.servicePrincipalId -or $sp.appId -ne $app.appId) { throw 'Enterprise application ID mismatch.' }
$assignments = @(Read-Pages "$spUrl/appRoleAssignedTo")
if (@($assignments | Where-Object { $_.principalId -notin $approvedUserIds }).Count) {
    throw 'Unexpected application assignment; do not broaden or delete unrelated access.'
}
if ($RemoveGuestAssignment) {
    $assignment = @($assignments | Where-Object principalId -eq $GuestUserId)
    if ($assignment.Count -gt 1) { throw 'Ambiguous guest assignment.' }
    if ($assignment.Count) { $null = Invoke-AppRest $config DELETE "$spUrl/appRoleAssignedTo/$($assignment[0].id)" }
    Write-Host 'Guest assignment absent. Existing sessions may survive until their original expiry; restore with normal directory.ps1.'
    return
}
$null = Invoke-AppRest $config PATCH $appUrl @{
    web = @{
        redirectUris = @("https://$($outputs.gatewayHost)/.auth/login/aad/callback")
        implicitGrantSettings = @{ enableIdTokenIssuance = $true; enableAccessTokenIssuance = $false }
    }
}
$null = Invoke-AppRest $config PATCH $spUrl @{ appRoleAssignmentRequired = $true }
$credentials = @(Read-Pages "$appUrl/federatedIdentityCredentials")
$expected = @{
    name = 'collage-easyauth'
    issuer = "https://login.microsoftonline.com/$($config.tenantId)/v2.0"
    subject = $outputs.authPrincipalId
    audiences = @('api://AzureADTokenExchange')
}
if ($credentials.Count -eq 0) {
    $null = Invoke-AppRest $config POST "$appUrl/federatedIdentityCredentials" $expected
} elseif ($credentials.Count -ne 1 -or $credentials[0].name -ne $expected.name -or
    $credentials[0].issuer -ne $expected.issuer -or $credentials[0].subject -ne $expected.subject -or
    ($credentials[0].audiences -join ',') -ne 'api://AzureADTokenExchange') {
    throw 'Federated trust differs from dedicated Easy Auth identity; no automatic replacement.'
}
foreach ($id in $approvedUserIds) {
    $existing = @($assignments | Where-Object principalId -eq $id)
    if ($existing.Count -gt 1 -or ($existing.Count -and $existing[0].appRoleId -ne '00000000-0000-0000-0000-000000000000')) {
        throw 'Unexpected application role assignment.'
    }
    if (-not $existing.Count) {
        $null = Invoke-AppRest $config POST "$spUrl/appRoleAssignedTo" @{
            principalId = $id; resourceId = $config.directory.servicePrincipalId
            appRoleId = '00000000-0000-0000-0000-000000000000'
        }
    }
}
if ($GrantIdentityConsent) {
    $resources = @(Read-Pages "$graph/servicePrincipals?`$filter=appId eq '00000003-0000-0000-c000-000000000000'")
    if ($resources.Count -ne 1) { throw 'Cannot uniquely resolve Microsoft Graph service principal for identity consent.' }
    $grants = @(Read-Pages "$graph/oauth2PermissionGrants?`$filter=clientId eq '$($sp.id)'")
    foreach ($grant in $grants) {
        $validPrincipal = ($grant.consentType -eq 'Principal' -and $grant.principalId -in $approvedUserIds) -or
            ($grant.consentType -eq 'AllPrincipals' -and $null -eq $grant.principalId)
        if (-not $validPrincipal -or $grant.resourceId -ne $resources[0].id -or
            [string]::IsNullOrWhiteSpace($grant.scope) -or
            @($grant.scope -split '\s+' | Where-Object { $_ -and $_ -notin @('openid','profile','email') }).Count) {
            throw 'Unexpected consent scope/principal; no automatic broadening.'
        }
    }
    $existing = @($grants | Where-Object consentType -eq 'AllPrincipals')
    if ($existing.Count -gt 1) { throw 'Ambiguous organizational consent grant.' }
    $body = @{ clientId = $sp.id; consentType = 'AllPrincipals'; principalId = $null; resourceId = $resources[0].id; scope = 'openid profile email' }
    $expectedScopes = 'email,openid,profile'
    if (-not $existing.Count -or
        (($existing[0].scope -split '\s+' | Where-Object { $_ } | Sort-Object -Unique) -join ',') -cne $expectedScopes) {
        if ($existing.Count) { $null = Invoke-AppRest $config PATCH "$graph/oauth2PermissionGrants/$($existing[0].id)" @{ scope = $body.scope } }
        else { $null = Invoke-AppRest $config POST "$graph/oauth2PermissionGrants" $body }
    }
    $readback = @(Read-Pages "$graph/oauth2PermissionGrants?`$filter=clientId eq '$($sp.id)'" |
        Where-Object consentType -eq 'AllPrincipals')
    if ($readback.Count -ne 1 -or $null -ne $readback[0].principalId -or
        $readback[0].clientId -ne $sp.id -or $readback[0].resourceId -ne $resources[0].id -or
        (($readback[0].scope -split '\s+' | Where-Object { $_ } | Sort-Object -Unique) -join ',') -cne $expectedScopes) {
        throw 'Organizational identity consent readback differs; inspect before retrying.'
    }
    Write-Host 'Organizational sign-in consent read back; user assignment and application admission remain required.'
}
Write-Host 'Directory setup complete. Record IDs are in the config, not staged. Review consent/readback before enabling ingress.'
