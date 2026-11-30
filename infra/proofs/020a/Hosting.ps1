function Assert-PublishingClient {
    $manifest = Get-Content -LiteralPath (Join-Path $script:PackageRoot 'package.json') -Raw | ConvertFrom-Json -AsHashtable
    $version = $manifest.devDependencies['@azure/static-web-apps-cli']
    $module = Join-Path $script:PackageRoot 'node_modules\@azure\static-web-apps-cli'
    $installedManifest = Join-Path $module 'package.json'
    $entry = Join-Path $module 'dist\cli\bin.js'
    if ($version -notmatch '^\d+\.\d+\.\d+$' -or
        -not (Test-Path -LiteralPath $installedManifest -PathType Leaf) -or
        -not (Test-Path -LiteralPath $entry -PathType Leaf)) {
        throw 'Pinned proof-local SWA CLI missing. Install explicitly with npm ci in infra\proofs\020a; no automatic installation.'
    }
    $installed = Get-Content -LiteralPath $installedManifest -Raw | ConvertFrom-Json -AsHashtable
    if ($installed.version -cne $version) { throw 'Installed SWA CLI differs from the exact package pin. Restore with explicit npm ci.' }
    return @{
        path = $entry; version = $version
        sha256 = (Get-FileHash -LiteralPath $entry -Algorithm SHA256).Hash
        node = (Get-Command node.exe -CommandType Application -ErrorAction Stop).Source
    }
}

function Get-GatewayPublisherPrerequisite {
    param([string]$Action)
    $validated = Assert-PublishingClient
    if ($Action -eq 'Preflight') { return $validated }
    if (-not $script:State.ContainsKey('publisherPreflight') -or
        $script:State.publisherPreflight.runId -ne $script:State.runId -or
        $script:State.publisherPreflight.packageHash -ne $script:State.packageHash) {
        throw 'Successful gate3 preflight with the pinned proof-local SWA CLI required before publishing or provisioning.'
    }
    $review = $script:State.publisherPreflight
    if ($validated.path -cne $review.path -or $validated.sha256 -cne $review.sha256 -or
        $validated.version -cne $review.version -or $validated.node -cne $review.node) {
        throw 'Publisher differs from the reviewed gate3 preflight. Trigger a new preflight explicitly.'
    }
    return $validated
}

function Assert-FunctionsHostVersion {
    param([string]$Version)
    if ($Version -notmatch '^4(?:\.\d+){1,3}$') { throw 'Actual user-reviewed Functions host v4 metadata required, not Core Tools/app-setting version or a fallback.' }
}

function Invoke-Preflight {
    param([int]$Gate, [hashtable]$Publisher)
    if ($Gate -eq 3) {
        if (-not $Publisher) { throw 'Gate3 requires the reviewed local publisher before cloud preflight.' }
        $Publisher = Assert-PublishingClient
    }
    $providers = @('Microsoft.Web','Microsoft.Storage','Microsoft.ManagedIdentity')
    if ($Gate -eq 3) { $providers += 'Microsoft.Cdn' }
    foreach ($provider in $providers) {
        $value = Invoke-Az @('provider','show','--namespace',$provider)
        if ($value.registrationState -ne 'Registered') { throw "Provider $provider is not registered. No registration is performed." }
        if ($Gate -eq 3 -and $provider -eq 'Microsoft.Web') {
            $staticTypes = @($value.resourceTypes | Where-Object { $_.resourceType -eq 'staticSites' })
            if ($staticTypes.Count -ne 1 -or 'eastus2' -notin @($staticTypes[0].locations | ForEach-Object { ($_ -replace '\s','').ToLowerInvariant() })) {
                throw 'Static Web Apps East US 2 availability not verified. No provisioning.'
            }
        }
    }
    $regions = Invoke-Az @('functionapp','list-flexconsumption-locations')
    if (-not @($regions | Where-Object { $_.name -eq 'eastus' }).Count) { throw 'East US Flex availability not verified.' }
    $runtimes = Invoke-Az @('functionapp','list-flexconsumption-runtimes','--location','eastus','--runtime','python')
    if (-not (($runtimes | ConvertTo-Json -Depth 20) -match '3\.12')) { throw 'Python 3.12 Flex runtime not verified.' }
    $permissions = Invoke-Rest GET "https://management.azure.com/subscriptions/$($script:Target.subscriptionId)/providers/Microsoft.Authorization/permissions?api-version=2022-04-01" $null
    if (-not $permissions.value.Count) { throw 'No effective subscription permission inventory returned.' }
    $required = @('Microsoft.Resources/deployments/write','Microsoft.Resources/deployments/whatIf/action')
    if ($Gate -eq 1) {
        $required += @('Microsoft.Resources/subscriptions/resourceGroups/write','Microsoft.Authorization/roleAssignments/write',
            'Microsoft.Web/serverfarms/write','Microsoft.Web/sites/write','Microsoft.ManagedIdentity/userAssignedIdentities/write',
            'Microsoft.Storage/storageAccounts/write')
    } elseif ($Gate -eq 2) { $required += 'Microsoft.Web/sites/config/write' }
    else { $required += @('Microsoft.Cdn/profiles/write','Microsoft.Web/staticSites/write','Microsoft.Web/sites/write') }
    foreach ($action in $required) {
        $allowed = $false
        foreach ($permission in $permissions.value) {
            $grants = @($permission.actions | Where-Object { $action -like $_ }).Count -gt 0
            $excluded = @($permission.notActions | Where-Object { $action -like $_ }).Count -gt 0
            if ($grants -and -not $excluded) { $allowed = $true }
        }
        if (-not $allowed) { throw "Missing effective permission: $action. No permission grant is performed." }
    }
    $details = @{ region = 'eastus'; runtime = 'python3.12'; requiredPermissionsObserved = $true }
    if ($Gate -eq 3) {
        $script:State.publisherPreflight = @{
            path = $Publisher.path; sha256 = $Publisher.sha256; version = $Publisher.version; node = $Publisher.node; runId = $script:State.runId
            packageHash = $script:State.packageHash; utc = [DateTime]::UtcNow.ToString('o')
        }
        $details.publisher = $script:State.publisherPreflight
        Save-State
    }
    Add-Operation $Gate 'Preflight' 'passed' $details
    Write-Host 'Preflight read completed; permission/provider/runtime findings are not deployment acceptance. Review current prices separately.'
}

function Get-DeclaredGateResourceIds {
    param([int]$Gate)
    $base = "/subscriptions/$($script:Target.subscriptionId)/resourceGroups/$($script:Target.resourceGroup)/providers"
    $slug = $script:Target.slug
    if ($Gate -eq 2) { return @("$base/Microsoft.Web/sites/p020a-$slug-func/config/authsettingsV2") }
    if ($Gate -ne 3) { return @() }
    $profile = "$base/Microsoft.Cdn/profiles/p020a-$slug-fd"
    return @(
        "$base/Microsoft.Web/staticSites/p020a-$slug-swa", $profile,
        "$profile/afdEndpoints/p020a-$slug",
        "$profile/originGroups/functions", "$profile/originGroups/functions/origins/functions",
        "$profile/originGroups/static", "$profile/originGroups/static/origins/static",
        "$profile/ruleSets/proof", "$profile/ruleSets/proof/rules/denyrefresh",
        "$profile/ruleSets/proof/rules/privateorigin", "$profile/ruleSets/proof/rules/privatenocache",
        "$profile/afdEndpoints/p020a-$slug/routes/pages"
    )
}

function Get-PreviewInventory {
    param([int]$Gate, [array]$Changes)
    $prefix = "/subscriptions/$($script:Target.subscriptionId)/resourceGroups/$($script:Target.resourceGroup)"
    $declared = @(Get-DeclaredGateResourceIds $Gate)
    $known = @($script:State.ownedIds)
    if ($script:State.ContainsKey('allOwnedIds')) { $known += $script:State.allOwnedIds }
    $topIds = @(); $allIds = @(); $ignored = @()
    foreach ($change in $Changes) {
        $id = $change.resourceId
        if (-not ($id -eq $prefix -or $id.StartsWith("$prefix/",[StringComparison]::OrdinalIgnoreCase))) {
            throw 'What-if proposes an out-of-bound change.'
        }
        if ($change.changeType -eq 'Ignore') {
            if ($Gate -eq 1 -or $id -notin $known -or $id -in $declared) {
                throw 'Ignored resource is undeclared/unowned or required template expansion is incomplete.'
            }
            $ignored += $id
            Write-Host "Ignore (exact owned resource omitted by child-only template): $id"
            continue
        }
        if ($change.changeType -notin @('Create','Modify','NoChange','Deploy')) { throw 'What-if proposes an unsupported/delete change.' }
        if ($Gate -ge 2 -and $id -notin $declared -and ($id -notin $known -or $change.changeType -ne 'NoChange')) {
            throw 'Child-only template proposes an undeclared resource change; never expand/adopt unfamiliar inventory.'
        }
        $allIds += $id
        if ($id -match '/providers/(Microsoft\.Web/(sites|serverfarms|staticSites)|Microsoft\.Storage/storageAccounts|Microsoft\.ManagedIdentity/userAssignedIdentities|Microsoft\.Cdn/profiles)/[^/]+$') {
            if ($id.Split('/')[-1] -notmatch "^p020a(-$($script:Target.slug)-(func|plan|swa|host|auth|fd)|[a-z0-9]{13})$") {
                throw 'What-if contains an unrelated resource name.'
            }
            $topIds += $id
        } elseif ($id -ne $prefix -and $id -notmatch '/(config|basicPublishingCredentialsPolicies|blobServices|containers|roleAssignments|deployments|afdEndpoints|originGroups|origins|ruleSets|rules|routes)/') {
            throw 'Unexpected what-if resource type.'
        }
        Write-Host "$($change.changeType): $id"
    }
    foreach ($id in $declared) {
        if ($id -notin $allIds) { throw 'Required declared resource absent from expanded what-if results.' }
    }
    return @{ topIds = $topIds; allIds = $allIds; ignoredOwnedIds = $ignored }
}

function Invoke-Deployment {
    param([int]$Gate, [switch]$Deploy)
    if ($Gate -eq 3) { $null = Get-GatewayPublisherPrerequisite $(if ($Deploy) { 'Apply' } else { 'Preview' }) '' '' }
    $names = @{ 1 = 'gate1'; 2 = 'auth'; 3 = 'gateway' }
    $parameters = Get-Parameters $Gate
    if ($Gate -eq 1) { $parameters.resourceGroupName = $script:Target.resourceGroup }
    $files = Compile-Template $names[$Gate] $parameters
    $scope = if ($Gate -eq 1) { 'sub' } else { 'group' }
    $arguments = @('deployment',$scope)
    $arguments += if ($Deploy) { 'create' } else { 'what-if' }
    $arguments += @('--name',"020a-gate$Gate",'--template-file',$files.template,'--parameters',"@$($files.parameters)")
    if ($Gate -eq 1) { $arguments += @('--location','eastus') }
    else { $arguments += @('--resource-group',$script:Target.resourceGroup) }
    if (-not $Deploy) { $arguments += @('--no-pretty-print') }
    else { $arguments += '--no-wait' }
    if ($Deploy) {
        if (-not $script:State.previews.ContainsKey([string]$Gate)) { throw 'Explicit Preview must precede Apply.' }
        $preview = $script:State.previews[[string]$Gate]
        if ($preview.hash -ne $script:State.packageHash -or
            [DateTime]::UtcNow - (ConvertTo-ProofUtc $preview.utc) -gt [TimeSpan]::FromMinutes(30)) {
            throw 'Preview stale. Trigger a new Preview explicitly.'
        }
        # Record exact prospective ownership before create; a partial deployment
        # remains safely inspectable/cleanable rather than disappearing from ledger.
        $script:State.ownedIds = @($script:State.ownedIds + $preview.topIds | Select-Object -Unique)
        $previous = if ($script:State.ContainsKey('allOwnedIds')) { $script:State.allOwnedIds } else { @() }
        $script:State.allOwnedIds = @($previous + $preview.allIds | Select-Object -Unique)
        Save-State
    }
    $result = Invoke-Az $arguments
    if (-not $Deploy) {
        $inventory = Get-PreviewInventory $Gate $result.changes
        $script:State.previews[[string]$Gate] = @{
            utc = [DateTime]::UtcNow.ToString('o'); hash = $script:State.packageHash
            topIds = $inventory.topIds; allIds = $inventory.allIds; ignoredOwnedIds = $inventory.ignoredOwnedIds
        }
        Save-State
        return
    }
    $result = Wait-ProofDeployment $scope "020a-gate$Gate"
    $outputs = if ($Gate -eq 2) { @{} } else { $result.properties.outputs }
    if ($Gate -eq 1) { $outputs = $outputs.proofOutputs.value }
    foreach ($key in $outputs.Keys) {
        $value = $outputs[$key].value
        if ($key -ne 'ownedIds') { $script:State.outputs[$key] = $value }
    }

    $script:State.stage = $Gate
    $script:State.previews.Remove([string]$Gate)
    Save-State
}

function Wait-ProofDeployment {
    param([string]$Scope, [string]$Name)
    $subscription = $script:Target.subscriptionId
    $id = "/subscriptions/$subscription"
    if ($Scope -eq 'group') { $id += "/resourceGroups/$($script:Target.resourceGroup)" }
    $url = "https://management.azure.com$id/providers/Microsoft.Resources/deployments/${Name}?api-version=2022-09-01"
    $watch = [Diagnostics.Stopwatch]::StartNew()
    for ($attempt = 1; $attempt -le 30 -and $watch.Elapsed.TotalSeconds -lt 600; $attempt++) {
        $deployment = Invoke-Rest GET $url $null
        $status = $deployment.properties.provisioningState
        if ($status -eq 'Succeeded') { return $deployment }
        if ($status -in @('Failed','Canceled')) { throw 'Deployment failed/cancelled; raw details suppressed. No corrective retry.' }
        if ($attempt -lt 30 -and $watch.Elapsed.TotalSeconds -lt 580) { Start-Sleep -Seconds 20 }
    }
    throw 'Deployment readiness not established within 30 reads/600 seconds. Explicit state review required.'
}

function Update-AppSettings {
    param([hashtable]$Updates)
    $id = "$($script:State.outputs.appId)/config/appsettings"
    $settings = Invoke-Rest POST (Get-ArmUrl "$id/list" '2022-03-01') $null
    foreach ($key in $settings.properties.Keys) {
        if ($key -match '(?i)password|secret|token|instrumentationkey' -or
            $key -eq 'AzureWebJobsStorage' -or
            [string]$settings.properties[$key] -match '(?i)AccountKey=|SharedAccessSignature=|Bearer ') {
            throw 'Unexpected secret-bearing configuration; no settings file/update is written.'
        }
    }
    foreach ($key in $Updates.Keys) { $settings.properties[$key] = $Updates[$key] }
    $null = Invoke-Rest PUT (Get-ArmUrl $id '2022-03-01') @{ properties = $settings.properties }
}

function Set-FinalGateway {
    $null = Assert-DirectoryOwned
    $callback = "https://$($script:State.outputs.gatewayHost)/.auth/login/aad/callback"
    $null = Invoke-Rest PATCH "https://graph.microsoft.com/v1.0/applications/$($script:State.directory.applicationId)" @{
        web = @{ redirectUris = @($callback); implicitGrantSettings = @{ enableAccessTokenIssuance = $false; enableIdTokenIssuance = $true } }
    }
    Update-AppSettings @{ PROOF_ORIGIN = "https://$($script:State.outputs.gatewayHost)" }
    $parameters = Get-Parameters 2
    $parameters.externalHost = $script:State.outputs.gatewayHost
    $parameters.gateway = $true
    $files = Compile-Template 'auth' $parameters
    $null = Invoke-Az @('deployment','group','create','--resource-group',$script:Target.resourceGroup,
        '--name','020a-auth-gateway','--template-file',$files.template,'--parameters',"@$($files.parameters)",'--no-wait')
    $null = Wait-ProofDeployment 'group' '020a-auth-gateway'
    $null = Invoke-Rest PATCH (Get-ArmUrl $script:State.outputs.appId) @{
        properties = @{ siteConfig = @{
            ipSecurityRestrictionsDefaultAction = 'Deny'
            ipSecurityRestrictions = @(@{
                name = 'exact-frontdoor'; tag = 'ServiceTag'; ipAddress = 'AzureFrontDoor.Backend'
                action = 'Allow'; priority = 100; headers = @{ 'x-azure-fdid' = @($script:State.outputs.frontDoorId) }
            })
        } }
    }
    $script:State.directory.callback = 'gateway-only'
    $script:State.finalized = $true
    Save-State
}

function Set-Scale {
    param([int]$Maximum)
    if ($Maximum -notin @(1,2)) { throw 'Only max1 and explicitly temporary max2 are allowed.' }
    $site = Invoke-Rest GET (Get-ArmUrl $script:State.outputs.appId) $null
    $config = $site.properties.functionAppConfig
    $config.scaleAndConcurrency.maximumInstanceCount = $Maximum
    $null = Invoke-Rest PATCH (Get-ArmUrl $script:State.outputs.appId) @{
        properties = @{ functionAppConfig = $config }
    }
    $readback = Invoke-Rest GET (Get-ArmUrl $script:State.outputs.appId) $null
    if ($readback.properties.functionAppConfig.scaleAndConcurrency.maximumInstanceCount -ne $Maximum) {
        throw 'Requested scale was not effective; do not accept inflated defaults.'
    }
    $script:State.scaleMaximum = $Maximum
    if ($Maximum -eq 2) { $script:State.scaleTwoUtc = [DateTime]::UtcNow.ToString('o') }
    Save-State
}

function Get-ExplicitIngressRules {
    param([array]$Rules)
    foreach ($rule in $Rules) {
        if ($rule.ipAddress -eq 'Any' -and $rule.action -eq 'Deny' -and $rule.priority -eq [int]::MaxValue) { continue }
        $rule
    }
}

function Read-EffectiveSettings {
    param([int]$Gate, [string]$FunctionsHostVersion)
    if ($FunctionsHostVersion) { Assert-FunctionsHostVersion $FunctionsHostVersion }
    $site = Invoke-Rest GET (Get-ArmUrl $script:State.outputs.appId) $null
    $config = Invoke-Rest GET (Get-ArmUrl "$($script:State.outputs.appId)/config/web" '2022-03-01') $null
    $storage = Invoke-Rest GET (Get-ArmUrl $script:State.outputs.storageId '2023-05-01') $null
    $settings = Invoke-Rest POST (Get-ArmUrl "$($script:State.outputs.appId)/config/appsettings/list" '2022-03-01') $null
    $scale = $site.properties.functionAppConfig.scaleAndConcurrency
    $max = if ($script:State.ContainsKey('scaleMaximum')) { $script:State.scaleMaximum } else { 1 }
    if ($site.properties.functionAppConfig.runtime.name -ne 'python' -or $site.properties.functionAppConfig.runtime.version -ne '3.12' -or
        $scale.instanceMemoryMB -ne 512 -or $scale.maximumInstanceCount -ne $max -or $scale.triggers.http.perInstanceConcurrency -ne 1 -or
        $scale.alwaysReady.Count -ne 0 -or
        $site.properties.functionAppConfig.deployment.storage.authentication.type -ne 'UserAssignedIdentity' -or
        $site.properties.functionAppConfig.deployment.storage.authentication.userAssignedIdentityResourceId -ne $script:State.outputs.hostIdentityId -or
        $storage.properties.allowSharedKeyAccess -ne $false -or $storage.properties.allowBlobPublicAccess -ne $false -or
        $settings.properties.AzureWebJobsStorage__credential -ne 'managedidentity' -or
        $settings.properties.AzureWebJobsStorage__clientId -ne $script:State.outputs.hostClientId) { throw 'Runtime/storage/scale readback failed.' }
    $hostKeys = @($site.identity.userAssignedIdentities.Keys | Where-Object {
        [string]::Equals($_, $script:State.outputs.hostIdentityId, [StringComparison]::OrdinalIgnoreCase)
    })
    if ($hostKeys.Count -ne 1) { throw 'Expected host managed identity is not uniquely attached to the proof app.' }
    $hostPrincipalId = $site.identity.userAssignedIdentities[$hostKeys[0]].principalId
    $hostRoles = @(Invoke-Az @('role','assignment','list','--all','--assignee-object-id',$hostPrincipalId,'--fill-principal-name','false','--fill-role-definition-name','false'))
    $authRoles = @(Invoke-Az @('role','assignment','list','--all','--assignee-object-id',$script:State.outputs.authPrincipalId,'--fill-principal-name','false','--fill-role-definition-name','false'))
    if ($authRoles.Count -ne 0 -or $hostRoles.Count -ne 1 -or
        $hostRoles[0].scope -ne $script:State.outputs.storageId -or
        -not $hostRoles[0].roleDefinitionId.EndsWith('/b7e6dc6d-f1e8-4753-8033-0f276bb0955b')) {
        throw 'Identity role inventory differs from dedicated host Blob Owner only / Easy Auth no roles.'
    }
    foreach ($name in @('scm','ftp')) {
        $policy = Invoke-Rest GET (Get-ArmUrl "$($script:State.outputs.appId)/basicPublishingCredentialsPolicies/$name") $null
        if ($policy.properties.allow -ne $false) { throw 'Basic publishing authentication must remain disabled.' }
    }
    $scmRules = @(Get-ExplicitIngressRules $config.properties.scmIpSecurityRestrictions)
    $appRules = @(Get-ExplicitIngressRules $config.properties.ipSecurityRestrictions)
    if ($config.properties.scmIpSecurityRestrictionsUseMain -ne $false -or
        $config.properties.scmIpSecurityRestrictionsDefaultAction -ne 'Deny' -or
        $scmRules.Count -ne 1 -or $scmRules[0].action -ne 'Allow' -or
        $scmRules[0].ipAddress -ne $script:Target.operatorIpv4 -or
        $config.properties.ipSecurityRestrictionsDefaultAction -ne 'Deny') { throw 'Separate app/SCM ingress readback failed.' }
    if ($Gate -ge 2) {
        $auth = Invoke-Rest GET (Get-ArmUrl "$($script:State.outputs.appId)/config/authsettingsV2" '2022-03-01') $null
        $aad = $auth.properties.identityProviders.azureActiveDirectory
        if ($auth.properties.platform.enabled -ne $true -or $auth.properties.globalValidation.requireAuthentication -ne $true -or
            $auth.properties.globalValidation.unauthenticatedClientAction -ne 'Return401' -or
            $auth.properties.globalValidation.excludedPaths.Count -ne 0 -or
            $auth.properties.login.cookieExpiration.convention -ne 'FixedTime' -or
            $auth.properties.login.cookieExpiration.timeToExpiration -ne '00:05:00' -or
            $auth.properties.login.tokenStore.tokenRefreshExtensionHours -ne 0 -or $auth.properties.login.tokenStore.enabled -ne $false -or
            $aad.registration.clientSecretSettingName -ne 'OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID' -or
            $settings.properties.OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID -ne $script:State.outputs.authClientId -or
            $aad.registration.openIdIssuer -ne "https://login.microsoftonline.com/$($script:Target.tenantId)/v2.0" -or
            @($aad.validation.defaultAuthorizationPolicy.allowedPrincipals.identities).Count -ne 2 -or
            $script:Target.mainUserId -notin $aad.validation.defaultAuthorizationPolicy.allowedPrincipals.identities -or
            $script:Target.guestUserId -notin $aad.validation.defaultAuthorizationPolicy.allowedPrincipals.identities -or
            ($aad.login.loginParameters -join ' ') -match 'offline_access') { throw 'Easy Auth admission/session readback failed.' }
        $app = Assert-DirectoryOwned
        if ($app.web.implicitGrantSettings.enableIdTokenIssuance -ne $true -or
            $app.web.implicitGrantSettings.enableAccessTokenIssuance -ne $false) {
            throw 'Easy Auth hybrid login requires ID token issuance only; registration readback failed.'
        }
    }
    if ($Gate -eq 3) {
        if (-not $script:State.ContainsKey('finalized') -or -not $script:State.finalized) { throw 'Gate3 is not finalized.' }
        $rules = $appRules
        if ($rules.Count -ne 1 -or $rules[0].action -ne 'Allow' -or $rules[0].tag -ne 'ServiceTag' -or $rules[0].ipAddress -ne 'AzureFrontDoor.Backend' -or
            $rules[0].headers.'x-azure-fdid'.Count -ne 1 -or $rules[0].headers.'x-azure-fdid'[0] -ne $script:State.outputs.frontDoorId -or
            $settings.properties.PROOF_ORIGIN -ne "https://$($script:State.outputs.gatewayHost)" -or
            $auth.properties.httpSettings.forwardProxy.convention -ne 'Standard') { throw 'Final ingress/proxy readback failed; operator exception is forbidden.' }
        $profile = Invoke-Rest GET (Get-ArmUrl $script:State.outputs.profileId '2024-09-01') $null
        if ($profile.sku.name -ne 'Standard_AzureFrontDoor' -or $profile.properties.originResponseTimeoutSeconds -ne 120) { throw 'Gateway tier/timeout mismatch.' }
        $staticSite = Invoke-Rest GET (Get-ArmUrl $script:State.outputs.swaId '2023-12-01') $null
        if (($staticSite.location -replace '\s','') -ne 'eastus2' -or $staticSite.sku.name -ne 'Standard') {
            throw 'Static Web Apps region/tier readback mismatch.'
        }
        foreach ($group in @('functions','static')) {
            $originGroup = Invoke-Rest GET (Get-ArmUrl "$($script:State.outputs.profileId)/originGroups/$group" '2024-09-01') $null
            if ($originGroup.properties.ContainsKey('healthProbeSettings') -and $null -ne $originGroup.properties.healthProbeSettings) {
                throw 'Probe-disable compatibility unresolved: effective probes present. Stop rather than excluding private health from auth.'
            }
        }
        $registration = Assert-DirectoryOwned
        if ($registration.web.redirectUris.Count -ne 1 -or
            $registration.web.redirectUris[0] -ne "https://$($script:State.outputs.gatewayHost)/.auth/login/aad/callback") { throw 'Obsolete direct callback remains.' }
    } else {
        if ($appRules.Count -ne 1 -or $appRules[0].action -ne 'Allow' -or
            $appRules[0].ipAddress -ne $script:Target.operatorIpv4) { throw 'Operator-only ingress mismatch.' }
    }
    $safe = @{ runtime = 'python3.12'; memoryMiB = 512; maximum = $max; concurrency = 1; sharedKey = $false; basicAuth = $false
        identityStorage = $true; privateIngress = $true; sessionLiveOutcome = 'pending'
        functionsHostVersion = 'pending-user-host-metadata' }
    if ($FunctionsHostVersion) {
        $script:State.hostRuntimeEvidence = @{ version = $FunctionsHostVersion; source = 'user-reviewed-host-metadata'; utc = [DateTime]::UtcNow.ToString('o') }
        $safe.functionsHostVersion = $FunctionsHostVersion
        Save-State
    }
    Add-Operation $Gate 'Readback' 'passed' $safe
    return $safe
}

function Publish-Functions {
    $func = (Get-Command func.exe -CommandType Application -ErrorAction Stop).Source
    # Core Tools uses the current az user / ARM token when basic auth is disabled.
    # --subscription pins the explicit target; no publish profiles/keys requested.
    $null = Invoke-ProcessSafe $func @('azure','functionapp','publish',"p020a-$($script:Target.slug)-func",
        '--subscription',$script:Target.subscriptionId,'--python','--build','remote') (Join-Path $script:PackageRoot 'functions')
}

function Publish-Static {
    $validated = Get-GatewayPublisherPrerequisite 'Publish'
    $bundle = Join-Path $script:Target.stateDirectory 'static-bundle'
    [IO.Directory]::CreateDirectory($bundle) | Out-Null
    foreach ($name in @('index.html','proof.js','proof-core.mjs','proof.css')) {
        Copy-Item -LiteralPath (Join-Path $script:PackageRoot "ui\$name") -Destination (Join-Path $bundle $name)
    }
    $config = @{
        networking = @{ allowedIpRanges = @('AzureFrontDoor.Backend') }
        forwardingGateway = @{
            requiredHeaders = @{ 'X-Azure-FDID' = $script:State.outputs.frontDoorId }
            allowedForwardedHosts = @($script:State.outputs.gatewayHost)
        }
        routes = @(@{ route = '/api/*'; statusCode = 404 }, @{ route = '/.auth/*'; statusCode = 404 })
        globalHeaders = @{
            'Cache-Control' = 'no-store'; 'X-Content-Type-Options' = 'nosniff'
            'Content-Security-Policy' = "default-src 'self'; img-src 'self'; script-src 'self'; style-src 'self'; connect-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'"
        }
    }
    [IO.File]::WriteAllText((Join-Path $bundle 'staticwebapp.config.json'), ($config | ConvertTo-Json -Depth 20))
    [IO.File]::WriteAllText((Join-Path $bundle 'proof-config.js'),
        "export const proofRun = '$($script:State.runId)';")
    if ($script:State.outputs.gatewayHost -notmatch '^[a-z0-9.-]+\.azurefd\.net$') { throw 'Unexpected gateway host; no cross-origin page or publishing token generated.' }
    $crossOrigin = Get-Content -LiteralPath (Join-Path $script:PackageRoot 'ui\cross-origin.html') -Raw
    $crossOriginPath = Join-Path $script:Target.stateDirectory 'browser-cross-origin.html'
    [IO.File]::WriteAllText($crossOriginPath, $crossOrigin.Replace('__GATEWAY_ORIGIN__', "https://$($script:State.outputs.gatewayHost)"))
    Write-Host "Local native cross-origin page: $crossOriginPath"
    $token = $null
    $publisherEnvironment = @{
        SWA_CLI_DEBUG = 'log'
    }
    $previousEnvironment = @{}
    try {
        $secrets = Invoke-Az @('staticwebapp','secrets','list','--name',"p020a-$($script:Target.slug)-swa",'--resource-group',$script:Target.resourceGroup)
        $token = $secrets.properties.apiKey
        if ([string]::IsNullOrWhiteSpace($token)) { throw 'Publishing token unavailable; never fall back to interactive login.' }
        [Environment]::SetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN',$token,'Process')
        foreach ($key in $publisherEnvironment.Keys) {
            $previousEnvironment[$key] = [Environment]::GetEnvironmentVariable($key,'Process')
            [Environment]::SetEnvironmentVariable($key,$publisherEnvironment[$key],'Process')
        }
        # The publisher rejects a working directory inside its artifact folder.
        $null = Invoke-ProcessSafe $validated.node @($validated.path,'deploy',$bundle,
            '--env','production','--swa-config-location',$bundle,'--no-use-keychain') $script:PackageRoot -SensitiveValues @($token)
    } finally {
        [Environment]::SetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN',$null,'Process')
        [Environment]::SetEnvironmentVariable('DEPLOYMENT_TOKEN',$null,'Process')
        foreach ($key in $previousEnvironment.Keys) {
            [Environment]::SetEnvironmentVariable($key,$previousEnvironment[$key],'Process')
        }
        $token = $null
        $secrets = $null
    }
}
