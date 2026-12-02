#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$Bootstrap,
    [ValidateSet(30,480)][int]$SessionMinutes = 480,
    [ValidateSet(1,4,16)][int]$ExpectedHttpConcurrency = 16
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
$approvedUserIds = @($config.mainUserId) + $config.guestUserIds
if (-not $Cloud) { throw 'Readback is a cloud operation; explicit Cloud required.' }
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
function Read-Arm([string]$Id, [string]$Version = '2024-04-01') {
    Invoke-AppRest $config GET "https://management.azure.com${Id}?api-version=$Version"
}
function Require([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw "Readback mismatch: $Message." }
}
$site = Read-Arm $outputs.appId
$web = (Read-Arm "$($outputs.appId)/config/web" '2022-03-01').properties
$settings = (Invoke-AppRest $config POST "https://management.azure.com$($outputs.appId)/config/appsettings/list?api-version=2022-03-01" -Sensitive).properties
$auth = (Read-Arm "$($outputs.appId)/config/authsettingsV2" '2022-03-01').properties
$scale = $site.properties.functionAppConfig.scaleAndConcurrency
Require ($site.properties.functionAppConfig.runtime.name -eq 'python' -and
    $site.properties.functionAppConfig.runtime.version -eq '3.12' -and
    $scale.instanceMemoryMB -eq 2048 -and $scale.maximumInstanceCount -eq 1 -and
    $scale.triggers.http.perInstanceConcurrency -eq $ExpectedHttpConcurrency -and @($scale.alwaysReady).Count -eq 0) 'runtime/capacity'
$base = "/subscriptions/$($config.subscriptionId)/resourceGroups/$($config.resourceGroup)/providers"
$hostId = "$base/Microsoft.ManagedIdentity/userAssignedIdentities/$($config.namePrefix)-host"
$hostIdentity = Read-Arm $hostId '2023-01-31'
$workload = Read-Arm $outputs.workloadIdentityId '2023-01-31'
$authIdentity = Read-Arm $outputs.authIdentityId '2023-01-31'
$insights = Read-Arm $outputs.insightsId '2020-02-02'
$workspace = Read-Arm $outputs.workspaceId '2023-09-01'
Require ($insights.properties.WorkspaceResourceId -ieq $outputs.workspaceId -and
    -not [string]::IsNullOrWhiteSpace($insights.properties.ConnectionString) -and
    $insights.properties.DisableLocalAuth -eq $true -and $insights.properties.DisableIpMasking -eq $false -and
    $workspace.properties.retentionInDays -eq 30 -and $workspace.properties.features.disableLocalAuth -eq $true) 'monitoring workspace/authentication'
foreach ($id in @($hostId,$outputs.workloadIdentityId,$outputs.authIdentityId)) {
    Require (@($site.identity.userAssignedIdentities.Keys | Where-Object { $_ -ieq $id }).Count -eq 1) 'attached identity'
}
$deploymentAuth = $site.properties.functionAppConfig.deployment.storage.authentication
Require ($deploymentAuth.type -eq 'UserAssignedIdentity' -and
    $deploymentAuth.userAssignedIdentityResourceId -ieq $hostId) 'deployment identity'
$expectedSettings = @{
    AI_COLLAGE_MODE='Hosted'; AI_COLLAGE_API_AUTHORITY=$outputs.appHost; AI_COLLAGE_UI_ORIGIN="https://$($outputs.gatewayHost)"
    AI_COLLAGE_TENANT_ID=$config.tenantId; AI_COLLAGE_APPROVED_IDS=($approvedUserIds -join ',')
    AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID=$workload.properties.clientId
    AI_COLLAGE_STORAGE_BACKEND='Blob'; AI_COLLAGE_BLOB_ACCOUNT_URL="https://$($config.dataStorageName).blob.core.windows.net"
    AI_COLLAGE_BLOB_CONTAINER=$config.container; AI_COLLAGE_BLOB_NAMESPACE=$config.namespace
    AI_COLLAGE_LIVE=$(if ($config.liveModelsEnabled) { '1' } else { '0' }); AI_COLLAGE_DATA_DIR='/tmp/ai-collage'
    AzureWebJobsStorage__accountName=$config.hostStorageName; AzureWebJobsStorage__credential='managedidentity'
    AzureWebJobsStorage__clientId=$hostIdentity.properties.clientId
    OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID=$authIdentity.properties.clientId
    APPLICATIONINSIGHTS_CONNECTION_STRING=$insights.properties.ConnectionString
    APPLICATIONINSIGHTS_AUTHENTICATION_STRING="Authorization=AAD;ClientId=$($hostIdentity.properties.clientId)"
    FUNCTIONS_REQUEST_BODY_SIZE_LIMIT='167772160'
}
foreach ($key in $expectedSettings.Keys) { Require ($settings.ContainsKey($key) -and $settings[$key] -ceq $expectedSettings[$key]) "setting $key" }
foreach ($key in @('AzureWebJobsStorage','AI_COLLAGE_BLOB_SUBSCRIPTION_ID','AI_COLLAGE_BLOB_PROOF_LEDGER')) {
    Require (-not $settings.ContainsKey($key)) "unexpected development/key setting $key"
}
foreach ($name in @($config.hostStorageName,$config.dataStorageName)) {
    $storage = Read-Arm "$base/Microsoft.Storage/storageAccounts/$name" '2023-05-01'
    Require ($storage.properties.allowSharedKeyAccess -eq $false -and $storage.properties.allowBlobPublicAccess -eq $false -and
        $storage.properties.supportsHttpsTrafficOnly -eq $true -and $storage.properties.minimumTlsVersion -eq 'TLS1_2') 'private keyless storage'
}
$cors = (Read-Arm "$($outputs.dataStorageId)/blobServices/default" '2023-05-01').properties.cors.corsRules
Require (@($cors).Count -eq 1 -and ($cors[0].allowedOrigins -join ',') -ceq "https://$($outputs.gatewayHost)" -and
    (($cors[0].allowedMethods | Sort-Object) -join ',') -ceq 'GET,HEAD' -and ($cors[0].allowedHeaders -join ',') -ceq '' -and
    (($cors[0].exposedHeaders | Sort-Object) -join ',') -ceq 'Content-Length,Content-Type,x-ms-request-id' -and
    $cors[0].maxAgeInSeconds -eq 600) 'exact Blob read CORS'
foreach ($name in @('scm','ftp')) {
    Require ((Read-Arm "$($outputs.appId)/basicPublishingCredentialsPolicies/$name").properties.allow -eq $false) 'publishing basic authentication'
}
$rules = @($web.ipSecurityRestrictions | Where-Object { $_.priority -ne [int]::MaxValue })
Require ($web.ipSecurityRestrictionsDefaultAction -eq 'Deny' -and $web.scmIpSecurityRestrictionsUseMain -eq $false -and
    $web.scmIpSecurityRestrictionsDefaultAction -eq 'Deny') 'separate default-deny origins'
$scm = @($web.scmIpSecurityRestrictions | Where-Object { $_.priority -ne [int]::MaxValue })
Require ($scm.Count -eq 1 -and $scm[0].action -eq 'Allow' -and $scm[0].ipAddress -eq $config.publisherIpv4Cidr) 'publisher restriction'
if ($Bootstrap) { Require ($rules.Count -eq 0) 'closed bootstrap' }
else {
    Require ($rules.Count -eq 1 -and $rules[0].action -eq 'Allow' -and $rules[0].tag -eq 'ServiceTag' -and
        $rules[0].ipAddress -eq 'AzureFrontDoor.Backend' -and
        ($rules[0].headers.'x-azure-fdid' -join ',') -eq $outputs.frontDoorId) 'exact Front Door ingress'
}
$expiration = if ($SessionMinutes -eq 480) { '08:00:00' } else { '00:30:00' }
Require ($auth.platform.enabled -eq $true -and $auth.globalValidation.requireAuthentication -eq $true -and
    $auth.globalValidation.unauthenticatedClientAction -eq 'Return401' -and
    @($auth.globalValidation.excludedPaths).Count -eq 0 -and
    $auth.login.cookieExpiration.convention -eq 'FixedTime' -and $auth.login.cookieExpiration.timeToExpiration -eq $expiration -and
    $auth.login.tokenStore.enabled -eq $false -and $auth.login.tokenStore.tokenRefreshExtensionHours -eq 0 -and
    $auth.httpSettings.forwardProxy.convention -eq 'Standard' -and $auth.httpSettings.requireHttps -eq $true) 'auth/session policy'
if (-not $Bootstrap) {
    $aad = $auth.identityProviders.azureActiveDirectory
    Require ($aad.registration.clientId -eq $config.directory.clientId -and
        $aad.registration.clientSecretSettingName -eq 'OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID' -and
        $aad.registration.openIdIssuer -eq "https://login.microsoftonline.com/$($config.tenantId)/v2.0" -and
        (($aad.validation.defaultAuthorizationPolicy.allowedPrincipals.identities | Sort-Object) -join ',') -eq
            (($approvedUserIds | Sort-Object) -join ',') -and
        ($aad.login.loginParameters -join ' ') -eq 'scope=openid profile email' -and
        ($aad.validation.allowedAudiences -join ',') -eq $config.directory.clientId -and
        ($auth.login.allowedExternalRedirectUrls -join ',') -eq "https://$($outputs.gatewayHost)/") 'AAD provider/admission'
    $app = Invoke-AppRest $config GET "https://graph.microsoft.com/v1.0/applications/$($config.directory.applicationObjectId)"
    Require ($app.appId -eq $config.directory.clientId -and
        ($app.web.redirectUris -join ',') -eq "https://$($outputs.gatewayHost)/.auth/login/aad/callback" -and
        $app.web.implicitGrantSettings.enableIdTokenIssuance -eq $true -and
        $app.web.implicitGrantSettings.enableAccessTokenIssuance -eq $false -and
        @($app.passwordCredentials).Count -eq 0 -and @($app.keyCredentials).Count -eq 0) 'registration/callback'
    $sp = Invoke-AppRest $config GET "https://graph.microsoft.com/v1.0/servicePrincipals/$($config.directory.servicePrincipalId)"
    Require ($sp.appId -eq $config.directory.clientId -and $sp.appRoleAssignmentRequired -eq $true) 'enterprise application'
    $federation = Invoke-AppRest $config GET "https://graph.microsoft.com/v1.0/applications/$($app.id)/federatedIdentityCredentials"
    Require ($federation.value.Count -eq 1 -and $federation.value[0].subject -eq $outputs.authPrincipalId -and
        $federation.value[0].issuer -eq "https://login.microsoftonline.com/$($config.tenantId)/v2.0" -and
        ($federation.value[0].audiences -join ',') -eq 'api://AzureADTokenExchange') 'secretless trust'
}
$profile = Read-Arm $outputs.profileId '2024-09-01'
$swa = Read-Arm $outputs.swaId '2023-12-01'
Require ($profile.sku.name -eq 'Standard_AzureFrontDoor' -and
    $profile.properties.originResponseTimeoutSeconds -eq 240 -and
    $swa.sku.name -eq 'Standard' -and ($swa.location -replace '\s','') -eq 'eastus2') 'gateway/static hosting'
$scrubbing = $profile.properties.logScrubbing
Require ($scrubbing.state -eq 'Enabled' -and
    @($scrubbing.scrubbingRules).Count -eq 2 -and
    (@($scrubbing.scrubbingRules | Where-Object { $_.state -eq 'Enabled' -and $_.selectorMatchOperator -eq 'EqualsAny' } | ForEach-Object matchVariable | Sort-Object) -join ',') -eq
        'RequestIPAddress,RequestUri') 'gateway log scrubbing'
$diagnostics = Read-Arm "$($outputs.profileId)/providers/Microsoft.Insights/diagnosticSettings/application-access" '2021-05-01-preview'
Require ($diagnostics.properties.workspaceId -ieq $outputs.workspaceId -and
    (@($diagnostics.properties.logs | Where-Object enabled | ForEach-Object category) -join ',') -eq 'FrontDoorAccessLog') 'gateway diagnostics'
foreach ($group in @('functions','static')) {
    $origin = Read-Arm "$($outputs.profileId)/originGroups/$group" '2024-09-01'
    Require (-not $origin.properties['healthProbeSettings']) 'protected origin probes disabled'
}
$expectedRoles = @{
    $hostIdentity.properties.principalId = @("$base/Microsoft.Storage/storageAccounts/$($config.hostStorageName)|b7e6dc6d-f1e8-4753-8033-0f276bb0955b",
        "$($outputs.insightsId)|3913510d-42f4-4e42-8a64-420c390055eb")
    $workload.properties.principalId = @("$($outputs.dataStorageId)/blobServices/default/containers/$($config.container)|ba92f5b4-2d11-453d-a403-e96b0029c9fe",
        "$($outputs.dataStorageId)|db58b8e5-c6ad-4a2a-8342-4190687cbf4a",
        "$($config.foundryResourceId)|5e0bd9bd-7b93-4f28-af87-19fc36ad61bd")
    $authIdentity.properties.principalId = @()
}
foreach ($principal in $expectedRoles.Keys) {
    $roles = @(Invoke-AppAz $config @('role','assignment','list','--all','--assignee-object-id',$principal,
        '--fill-principal-name','false','--fill-role-definition-name','false'))
    $actual = @($roles | ForEach-Object { "$($_.scope)|$($_.roleDefinitionId.Split('/')[-1])" } | Sort-Object)
    Require (($actual -join ',') -ieq (($expectedRoles[$principal] | Sort-Object) -join ',')) 'dedicated identity role inventory'
}
Write-Host "Configuration readback passed: Hosted, models $(if ($config.liveModelsEnabled) { 'enabled' } else { 'disabled' }), runtime, identities, storage, ingress and $SessionMinutes-minute policy."
Write-Host "HTTP concurrency: $ExpectedHttpConcurrency; maximum one instance, 2048 MiB, no always-ready instances."
Write-Host "Gateway: https://$($outputs.gatewayHost). This is configuration evidence, not browser/model acceptance."
Write-Host "Monitoring bindings checked; run retention.ps1 after real ingestion to verify $($config.logRetentionDays)-day table retention, not the 30-day workspace bootstrap default."
