$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\Common.ps1')
. (Join-Path $PSScriptRoot '..\Hosting.ps1')
. (Join-Path $PSScriptRoot '..\Directory.ps1')
. (Join-Path $PSScriptRoot '..\Verification.ps1')
$script:checks = 0
function Check { param([bool]$Value,[string]$Message); if (-not $Value) { throw $Message }; $script:checks++ }
function Reject { param([scriptblock]$Work); $failed = $false; try { & $Work } catch { $failed = $true }; Check $failed 'Expected explicit guard rejection.' }
$originalCulture = [Globalization.CultureInfo]::CurrentCulture
try {
    [Globalization.CultureInfo]::CurrentCulture = [Globalization.CultureInfo]::GetCultureInfo('en-IE')
    $expiry = [DateTime]::new(2026, 12, 1, 10, 24, 7, [DateTimeKind]::Utc)
    $loaded = (@{ expiresUtc = $expiry.ToString('o') } | ConvertTo-Json) | ConvertFrom-Json -AsHashtable
    Check ((ConvertTo-ProofUtc $loaded.expiresUtc) -eq $expiry) 'JSON-parsed approval expiry must remain December 1, not January 12.'
    Check ((ConvertTo-ProofUtc $expiry.ToString('o')) -eq $expiry) 'ISO preview timestamps must be parsed independently of operator locale.'
} finally {
    [Globalization.CultureInfo]::CurrentCulture = $originalCulture
}
$script:Target = @{ subscriptionId = '11111111-1111-1111-1111-111111111111'; tenantId = '22222222-2222-2222-2222-222222222222'
    resourceGroup = 'ai-collage-proof-020a-abcdef123456'; mainUserId = '33333333-3333-3333-3333-333333333333'; guestUserId = '44444444-4444-4444-4444-444444444444' }
$script:State = @{
    stage = 0; packageHash = 'offline-package'; accepted = @{}; approvals = @{}; ownedIds = @(); outputs = @{}; operations = @()
    counters = @{ automated = @{ '1' = 0; '2' = 0; '3' = 0 }; human = 0; signin = 0; refresh = 0; delay = 0 }
}
$diagnosticTokenBefore = [Environment]::GetEnvironmentVariable('PROOF_DIAGNOSTIC_TOKEN','Process')
try {
    [Environment]::SetEnvironmentVariable('PROOF_DIAGNOSTIC_TOKEN','OFFLINE-DIAGNOSTIC-VALUE','Process')
    $failure = $null
    try {
        $null = Invoke-ProcessSafe (Join-Path $script:RepositoryRoot 'api\.venv\Scripts\python.exe') @('-c',
            "import os,sys; print('Error: '+os.environ['PROOF_DIAGNOSTIC_TOKEN']+' https://example.invalid/?code=private-marker'); sys.exit(1)") -SensitiveValues @('OFFLINE-DIAGNOSTIC-VALUE')
    } catch { $failure = $_.Exception.Message }
    Check ($failure -and $failure.Contains('[REDACTED]') -and $failure.Contains('[URL OMITTED]')) 'Publisher failure must retain useful redacted diagnostics.'
    Check (-not $failure.Contains('OFFLINE-DIAGNOSTIC-VALUE') -and -not $failure.Contains('private-marker')) 'Publisher failure must not reveal tokens or URL credentials.'
} finally {
    [Environment]::SetEnvironmentVariable('PROOF_DIAGNOSTIC_TOKEN',$diagnosticTokenBefore,'Process')
}
$script:externalCalls = 0
function Invoke-Az { param([string[]]$Arguments); $script:externalCalls++; throw 'MOCK: no real external invocation permitted.' }
function Save-State {}
Reject { Assert-Cloud -Cloud $false -Apply $false -Mutation $false -Gate 1 }
Reject { Assert-Cloud -Cloud $true -Apply $false -Mutation $true -Gate 1 -Acknowledgement $script:Target.resourceGroup }
Reject { Assert-Cloud -Cloud $true -Apply $true -Mutation $true -Gate 1 -Acknowledgement 'ai-collage-dev' }
Reject { Assert-Cloud -Cloud $true -Apply $false -Mutation $false -Gate 1 }
Reject { Assert-Stage 2 }
Reject { Assert-Stage 3 }
$script:State.approvals['1'] = @{ reviewed = $true }
Assert-Cloud -Cloud $true -Apply $false -Mutation $false -Gate 1
Check ($script:externalCalls -eq 0) 'Guards must execute without cloud reads.'
$gate1Outputs = @{
    appId = '/proof/functions'; appHost = 'p020a-abcdef123456-func.azurewebsites.net'
    storageId = '/proof/storage'; storageName = 'p020atest'
    hostIdentityId = '/proof/host'; hostClientId = '11111111-1111-1111-1111-111111111111'
    authIdentityId = '/proof/auth'; authClientId = '22222222-2222-2222-2222-222222222222'
    authPrincipalId = '33333333-3333-3333-3333-333333333333'
}
Assert-FixtureHost $gate1Outputs.appHost $gate1Outputs
Check (-not $gate1Outputs.ContainsKey('gatewayHost') -and -not $gate1Outputs.ContainsKey('swaHost')) 'Gate1 regression must use the real pre-gateway output shape.'
Reject { Assert-FixtureHost 'unconfirmed.azurefd.net' $gate1Outputs }
Assert-FixtureHost $gate1Outputs.appHost $gate1Outputs # gate2 retains this output shape
$laterOutputs = $gate1Outputs.Clone()
$laterOutputs.gatewayHost = 'confirmed.azurefd.net'
$laterOutputs.swaHost = 'confirmed.azurestaticapps.net'
Assert-FixtureHost $laterOutputs.gatewayHost $laterOutputs
Assert-FixtureHost $laterOutputs.swaHost $laterOutputs
Check ($script:externalCalls -eq 0) 'Hostname admission must not discover missing cloud outputs.'
$script:State.accepted['1'] = @{}
$script:State.stage = 2
Reject { Assert-Stage 1 -Mutation }
Assert-Stage 2
Reject { Get-ArmUrl '/subscriptions/other/resourceGroups/ai-collage-dev/providers/Microsoft.Web/sites/dev' }
Reject { Read-Target (Join-Path $PSScriptRoot '..\target.example.json') }
Consume-Request 1 -Count 20
Reject { Consume-Request 1 }
Check ($script:State.counters.automated['1'] -eq 20) 'Cap must not inflate on rejection.'
Consume-Request 2 -Count 2 -Delayed 4
Reject { Consume-Request 3 -Delayed 1 }
Check ($script:State.counters.delay -eq 4) 'Global delayed cap failed.'
Reject { Assert-TeardownPreview }
$script:State.teardownPreview = @{ utc = [DateTime]::UtcNow.AddHours(-1).ToString('o'); inventory = @() }
Reject { Assert-TeardownPreview }
Reject { Invoke-Rest GET 'https://management.azure.com/subscriptions/foreign/resourceGroups/dev' $null }
Check ($script:externalCalls -eq 0) 'No external cloud call expected in tests.'

# Mock exact ownership responses; unrelated resources must fail before mutation.
function Invoke-Az {
    param([string[]]$Arguments)
    if ($Arguments[0] -eq 'group' -and $Arguments[1] -eq 'exists') { return $true }
    if ($Arguments[0] -eq 'group') { return @{ tags = @{ proof = '020a'; proofRun = 'offline-run' } } }
    return @(@{ id = '/unrelated'; tags = @{ proof = '020a'; proofRun = 'offline-run' } })
}
$script:State.runId = 'offline-run'
Reject { Assert-OwnedInventory }
function Invoke-Az {
    param([string[]]$Arguments)
    if ($Arguments[1] -eq 'exists') { return $true }
    return @{ tags = @{ proof = 'other'; proofRun = 'offline-run' } }
}
Reject { Assert-OwnedInventory }

$auth = Get-Content (Join-Path $PSScriptRoot '..\bicep\auth.bicep') -Raw
Check ($auth -match 'OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID' -and $auth -match 'FixedTime' -and $auth -match "00:05:00") 'Auth invariants missing.'
$gateway = Get-Content (Join-Path $PSScriptRoot '..\bicep\gateway.bicep') -Raw
Check ($gateway -match 'UrlDecode' -and $gateway -match 'Lowercase' -and $gateway -match "sourcePattern: '/'" -and
    $gateway -match 'preserveUnmatchedPath: false' -and $gateway -match "cacheConfiguration: null") 'Refresh/cache rules missing.'
$publish = Get-Content (Join-Path $PSScriptRoot '..\Hosting.ps1') -Raw
Check ($publish -match 'no automatic installation' -and
    $publish -match 'SetEnvironmentVariable\(''SWA_CLI_DEPLOYMENT_TOKEN'',\$null,''Process''\)' -and
    $publish -match 'SetEnvironmentVariable\(''DEPLOYMENT_TOKEN'',\$null,''Process''\)') 'Publishing secret/no-install guard missing.'
Reject { Publish-Static }

# Concrete auth updates/scale patches preserve runtime/deployment fields.
$script:requests = @()
$script:State.outputs = @{
    appId = "/subscriptions/$($script:Target.subscriptionId)/resourceGroups/$($script:Target.resourceGroup)/providers/Microsoft.Web/sites/proof"
}
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    $script:requests += @{ method = $Method; url = $Url; body = $Body }
    if ($Method -eq 'POST') { return @{ properties = @{ PROOF_ORIGIN = 'https://direct.invalid'; AzureWebJobsStorage__credential = 'managedidentity'; DEPLOYMENT_SETTING = 'retain' } } }
    return @{}
}
Update-AppSettings @{ PROOF_ORIGIN = 'https://gateway.invalid' }
$put = $script:requests[-1]
Check ($put.method -eq 'PUT' -and $put.body.properties.DEPLOYMENT_SETTING -eq 'retain' -and
    $put.body.properties.AzureWebJobsStorage__credential -eq 'managedidentity' -and
    $put.body.properties.PROOF_ORIGIN -eq 'https://gateway.invalid') 'Auth settings reset unrelated deployment settings.'
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    if ($Method -eq 'POST') { return @{ properties = @{ BAD_SECRET = 'do-not-persist' } } }
    throw 'Secret must be rejected before PUT.'
}
Reject { Update-AppSettings @{ PROOF_ORIGIN = 'https://gateway.invalid' } }
$script:scale = 1
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    if ($Method -eq 'PATCH') {
        Check ($Body.properties.functionAppConfig.deployment.storage.value -eq 'https://dedicated.invalid/deployment') 'Scale patch changed deployment storage.'
        Check ($Body.properties.functionAppConfig.runtime.version -eq '3.12') 'Scale patch changed runtime.'
        $script:scale = $Body.properties.functionAppConfig.scaleAndConcurrency.maximumInstanceCount
        return @{}
    }
    return @{ properties = @{ functionAppConfig = @{
        runtime = @{ name = 'python'; version = '3.12' }
        deployment = @{ storage = @{ value = 'https://dedicated.invalid/deployment' } }
        scaleAndConcurrency = @{ maximumInstanceCount = $script:scale; instanceMemoryMB = 512 }
    } } }
}
Set-Scale 2
Check ($script:State.scaleMaximum -eq 2) 'Temporary scale readback failed.'
Set-Scale 1
Check ($script:State.scaleMaximum -eq 1) 'Scale restoration failed.'
Reject { Set-Scale 40 }

# Management readiness stops at 30 observations, no automatic fixture retry.
$script:polls = 0
function Start-Sleep {}
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    $script:polls++
    return @{ properties = @{ provisioningState = 'Running' } }
}
$waitError = $null
try { Wait-ProofDeployment 'group' '020a-gate1' } catch { $waitError = $_.Exception.Message }
Check ($waitError -eq 'Deployment readiness not established within 30 reads/600 seconds. Explicit state review required.') "Unexpected readiness failure: $waitError"
Check ($script:polls -eq 30) 'Readiness polling must be bounded to exactly 30 maximum.'
$script:staticLocations = @('East US')
$script:regionDiscoveryCalls = 0
function Invoke-Az {
    param([string[]]$Arguments)
    if ($Arguments[0] -eq 'provider') { return @{ registrationState = 'Registered'; resourceTypes = @(@{ resourceType = 'staticSites'; locations = $script:staticLocations }) } }
    if ($Arguments[1] -eq 'list-flexconsumption-locations') {
        $script:regionDiscoveryCalls++
        Check ('--runtime' -notin $Arguments) 'Region query must not use --runtime without --show-details; runtimes are checked separately.'
        return @(@{ name = 'eastus' })
    }
    Check ('--runtime' -in $Arguments -and 'python' -in $Arguments) 'Required --runtime python omitted.'
    return @(@{ version = '3.12' })
}
function Add-Operation {}
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    return @{ value = @(@{ actions = @('*'); notActions = @() }) }
}
Invoke-Preflight 1
$localPublisherReview = Assert-PublishingClient
$discoveryBefore = $script:regionDiscoveryCalls
Reject { Invoke-Preflight 3 $localPublisherReview }
Check ($script:regionDiscoveryCalls -eq $discoveryBefore) 'Unsupported SWA region must stop before later discovery or provisioning.'
$script:staticLocations = @('East US 2')
Invoke-Preflight 3 $localPublisherReview
Check ($script:State.publisherPreflight.sha256 -eq $localPublisherReview.sha256) 'Supported SWA region must permit the reviewed preflight.'
function Invoke-Rest {
    param([string]$Method,[string]$Url,[object]$Body)
    return @{ value = @(@{ actions = @('*'); notActions = @('Microsoft.Authorization/*/write') }) }
}
Reject { Invoke-Preflight 1 }

# Real target parsing/guards with mocked file contents, no state files written.
$validTarget = @{
    schema = 1; subscriptionId = $script:Target.subscriptionId; tenantId = $script:Target.tenantId
    mainUserId = $script:Target.mainUserId; guestUserId = $script:Target.guestUserId
    operatorIpv4 = '8.8.8.8/32'; slug = 'abcdef123456'; resourceGroup = 'ai-collage-proof-020a-abcdef123456'
    stateDirectory = 'C:\020a-offline-test-external-path-never-created'
}
function Get-Content { param([string]$LiteralPath,[switch]$Raw); return ($validTarget | ConvertTo-Json) }
$parsed = Read-Target 'mock-target'
Check ($parsed.resourceGroup -eq $validTarget.resourceGroup) 'Valid explicit target rejected.'
foreach ($bad in @('ai-collage-dev','foundry','ai-collage-proof-020a-unrelated')) {
    $validTarget.resourceGroup = $bad
    Reject { Read-Target 'mock-target' }
}
$validTarget.resourceGroup = 'ai-collage-proof-020a-abcdef123456'
$validTarget.stateDirectory = $script:PackageRoot
Reject { Read-Target 'mock-target' }
$validTarget.stateDirectory = 'C:\020a-offline-test-external-path-never-created'
$validTarget.operatorIpv4 = '0.0.0.0/0'
Reject { Read-Target 'mock-target' }
$validTarget.operatorIpv4 = '8.8.8.8/32'
$validTarget.guestUserId = $validTarget.mainUserId
Reject { Read-Target 'mock-target' }
Remove-Item Function:\Get-Content

# A complete local acceptance record advances only its gate; incomplete evidence
# and arbitrary credential-like fields are rejected. Pure mocks, no live claim.
$script:State.stage = 1
$script:State.packageHash = 'offline-package'
$script:State.accepted = @{}
$script:State.operations = @(
    @{ gate = 1; action = 'Apply'; status = 'succeeded' },
    @{ gate = 1; action = 'Readback'; status = 'passed' },
    @{ gate = 1; action = 'Verify'; status = 'succeeded' },
    @{ gate = 1; action = 'Publish'; status = 'succeeded' },
    @{ gate = 1; action = 'Publish'; status = 'succeeded' },
    @{ gate = 1; action = 'Restart'; status = 'succeeded' }
)
$mockEvidence = @{
    runId = $script:State.runId; gate = 1; packageHash = 'offline-package'
    criteria = @{ startup = 'passed'; identityStorage = 'passed'; scale = 'passed'; republishRestart = 'passed'
        privateRejects = 'passed'; chargesRetention = 'passed' }; observations = @{ functionsHostMajor = 4 }
}
function Get-Content { param([string]$LiteralPath,[switch]$Raw); return ($mockEvidence | ConvertTo-Json -Depth 10) }
function Get-FileHash { param([string]$LiteralPath,[string]$Algorithm); return @{ Hash = 'offline-evidence-hash' } }
$mockEvidence.criteria.startup = 'unproven'
Reject { Accept-Gate 1 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.criteria.startup = 'passed'
$mockEvidence.observations.token = 'never accepted'
Reject { Accept-Gate 1 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.observations.Remove('token')
Reject { Accept-Gate 1 'C:\offline-never-created.json' $script:Target.resourceGroup }
$script:State.hostRuntimeEvidence = @{ version = '4.1048.400.0'; source = 'user-reviewed-host-metadata' }
Accept-Gate 1 'C:\offline-never-created.json' $script:Target.resourceGroup
Check ($script:State.accepted.ContainsKey('1') -and -not $script:State.accepted.ContainsKey('2')) 'Acceptance skipped a stage.'
Assert-Stage 2
Reject { Assert-Stage 1 -Mutation }
$acceptedGate1 = $script:State.accepted['1'] | ConvertTo-Json -Depth 20 -Compress
$script:State.stage = 2
$script:State.operations += @(
    @{ gate = 2; action = 'Apply'; status = 'succeeded' },
    @{ gate = 2; action = 'Readback'; status = 'passed' },
    @{ gate = 2; action = 'Verify'; status = 'succeeded' }
)
$mockEvidence = [IO.File]::ReadAllText((Join-Path $script:PackageRoot 'evidence-gate2.example.json')) | ConvertFrom-Json -AsHashtable
$mockEvidence.runId = $script:State.runId
$mockEvidence.packageHash = $script:State.packageHash
foreach ($key in @($mockEvidence.criteria.Keys)) {
    if ($mockEvidence.criteria[$key] -eq 'unproven') { $mockEvidence.criteria[$key] = 'passed' }
}
$mockEvidence.observations = @{
    functionsHostMajor = 4; cookieSecure = $true; cookieHttpOnly = $true; cookieSameSite = 'None'
    configuredCookieLifetimeSeconds = 300; sessionExpiryObserved = $true; crossOriginHttpStatus = 403
    guestExpiryAfterIdentitySeconds = 346; mainExpiryAfterIdentitySeconds = 560
}
$mockEvidence.schema = 1
Reject { Accept-Gate 2 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.schema = 2
$mockEvidence.observations.cookieSecure = 1
Reject { Accept-Gate 2 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.observations.cookieSecure = $true
$mockEvidence.criteria.restart = 'passed'
Reject { Accept-Gate 2 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.criteria.restart = 'not-tested'
$mockEvidence.observations.freshRemovedSigninDenied = $true
Reject { Accept-Gate 2 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.observations.Remove('freshRemovedSigninDenied')
$mockEvidence.criteria.forgedHeaders = 'unproven'
Reject { Accept-Gate 2 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.criteria.forgedHeaders = 'passed'
Accept-Gate 2 'C:\offline-never-created.json' $script:Target.resourceGroup
Check (($script:State.accepted['1'] | ConvertTo-Json -Depth 20 -Compress) -ceq $acceptedGate1) 'Limited gate2 closeout must preserve archived gate1 evidence.'
Assert-Stage 3
$script:State.stage = 3
$script:State.finalized = $true
$script:State.operations += @(
    @{ gate = 3; action = 'Apply'; status = 'succeeded' },
    @{ gate = 3; action = 'Readback'; status = 'passed'; details = @{ maximum = 1 } },
    @{ gate = 3; action = 'Verify'; status = 'succeeded' }
)
$mockEvidence = [IO.File]::ReadAllText((Join-Path $script:PackageRoot 'evidence-gate3.example.json')) | ConvertFrom-Json -AsHashtable
$mockEvidence.runId = $script:State.runId
$mockEvidence.packageHash = $script:State.packageHash
foreach ($key in @($mockEvidence.criteria.Keys)) {
    if ($mockEvidence.criteria[$key] -eq 'unproven') { $mockEvidence.criteria[$key] = 'passed' }
}
$mockEvidence.observations = @{
    functionsHostMajor = 4; delaySeconds = 60; crossOriginHttpStatus = 403
    refreshDenied = $true; sessionExpiryObserved = $true; noPrivateUiRetained = $true
}
$mockEvidence.criteria.twoWorkers = 'passed'
Reject { Accept-Gate 3 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.criteria.twoWorkers = 'skipped'
$mockEvidence.criteria.refreshAliases = 'passed'
Reject { Accept-Gate 3 'C:\offline-never-created.json' $script:Target.resourceGroup }
$mockEvidence.criteria.refreshAliases = 'not-tested'
$script:State.operations[-2].details.maximum = 2
Reject { Accept-Gate 3 'C:\offline-never-created.json' $script:Target.resourceGroup }
$script:State.operations[-2].details.maximum = 1
Accept-Gate 3 'C:\offline-never-created.json' $script:Target.resourceGroup
Remove-Item Function:\Get-Content
Remove-Item Function:\Get-FileHash

$reviewScratch = Join-Path $script:PackageRoot ".offline\review-$([guid]::NewGuid().ToString('N'))"
$script:Target.stateDirectory = $reviewScratch
$script:State.stage = 2
$script:State.packageHash = 'A' * 64
$script:State.approvals['2'] = @{ packageHash = $script:State.packageHash; expiresUtc = '2026-12-01T11:29:33Z' }
$script:State.previews = @{ '2' = @{ stale = $true } }
$script:State.publisherPreflight = @{ stale = $true }
$preservedAccepted = $script:State.accepted | ConvertTo-Json -Depth 30 -Compress
$preservedCounters = $script:State.counters | ConvertTo-Json -Depth 10 -Compress
function Get-PackageHash { return ('B' * 64) }
try {
    [IO.Directory]::CreateDirectory($reviewScratch) | Out-Null
    [IO.File]::WriteAllText((Join-Path $reviewScratch 'manifest.json'), ($script:State | ConvertTo-Json -Depth 30))
    Reject { Review-Package 2 ('A' * 64) 'wrong-group' }
    Reject { Review-Package 2 ('C' * 64) $script:Target.resourceGroup }
    Review-Package 2 ('A' * 64) $script:Target.resourceGroup
    Check ($script:State.packageHash -eq ('B' * 64) -and $script:State.approvals['2'].expiresUtc -eq '2026-12-01T11:29:33Z') 'Reviewed package must not extend approval expiry.'
    Check (($script:State.accepted | ConvertTo-Json -Depth 30 -Compress) -ceq $preservedAccepted -and
        ($script:State.counters | ConvertTo-Json -Depth 10 -Compress) -ceq $preservedCounters) 'Review must preserve accepted evidence and all counters.'
    Check (-not $script:State.previews.ContainsKey('2') -and -not $script:State.ContainsKey('publisherPreflight')) 'Package review must invalidate stale execution previews/publisher review.'
} finally {
    Remove-Item Function:\Get-PackageHash
    if (Test-Path -LiteralPath $reviewScratch) { Remove-Item -LiteralPath $reviewScratch -Recurse -Force }
}

# Publishing failure: real local bundle generation, MOCK cloud/process calls.
# Scratch is inside this isolated package, removed in finally; no token file.
$scratch = Join-Path $script:PackageRoot ".offline\publisher-$([guid]::NewGuid().ToString('N'))"
$script:Target.stateDirectory = $scratch
$script:Target.slug = 'abcdef123456'
$script:State.outputs.gatewayHost = 'offline-proof.azurefd.net'
$script:State.outputs.frontDoorId = '11111111-1111-1111-1111-111111111111'
$publisher = Assert-PublishingClient
$script:State.publisherPreflight = $publisher.Clone()
$script:State.publisherPreflight.runId = $script:State.runId
$script:State.publisherPreflight.packageHash = $script:State.packageHash
$script:publisherCalls = 0
function Invoke-Az { param([string[]]$Arguments); return @{ properties = @{ apiKey = 'OFFLINE-NOT-A-CREDENTIAL' } } }
function Invoke-ProcessSafe {
    param([string]$File,[string[]]$Arguments,[string]$WorkingDirectory,[string[]]$SensitiveValues)
    $script:publisherCalls++
    Check ($File -eq $publisher.node -and $Arguments[0] -eq $publisher.path -and
        $Arguments[1] -eq 'deploy' -and $Arguments[3] -eq '--env' -and
        $Arguments[4] -eq 'production' -and '--no-use-keychain' -in $Arguments) 'Publishing must use the reviewed official CLI, production environment and no keychain.'
    Check ('OFFLINE-NOT-A-CREDENTIAL' -notin $Arguments -and
        [Environment]::GetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN','Process') -eq 'OFFLINE-NOT-A-CREDENTIAL') 'Publishing token must be process environment only, never a CLI argument.'
    Check ([Environment]::GetEnvironmentVariable('SWA_CLI_DEBUG','Process') -eq 'log') 'Verbose credential logging must not be enabled.'
    Check ($WorkingDirectory -ceq $script:PackageRoot -and
        $WorkingDirectory -cne $Arguments[2] -and
        -not $WorkingDirectory.StartsWith($Arguments[2] + '\',[StringComparison]::OrdinalIgnoreCase)) 'Publisher working directory must be outside its artifact folder.'
    Check ($SensitiveValues.Count -eq 1 -and $SensitiveValues[0] -ceq 'OFFLINE-NOT-A-CREDENTIAL') 'Publisher diagnostics must redact the actual process-only token.'
    throw 'OFFLINE simulated publisher failure; raw stdout/stderr suppressed.'
}
$publisherDebugBefore = [Environment]::GetEnvironmentVariable('SWA_CLI_DEBUG','Process')
try {
    $failure = $null
    try { Publish-Static } catch { $failure = $_.Exception.Message }
    Check ($failure -ceq 'OFFLINE simulated publisher failure; raw stdout/stderr suppressed.') "Unexpected mocked publishing failure: $failure"
    Check ($script:publisherCalls -eq 1) 'Mock publisher dispatch missing.'
    Check ([string]([Environment]::GetEnvironmentVariable('SWA_CLI_DEBUG','Process')) -ceq [string]$publisherDebugBefore) 'CLI logging environment must be restored after publisher failure.'
    Check ([string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable('DEPLOYMENT_TOKEN','Process'))) 'Native token survived publisher failure.'
    Check ([string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN','Process'))) 'SWA token survived publisher failure.'
    $generated = Get-Content -LiteralPath (Join-Path $scratch 'static-bundle\staticwebapp.config.json') -Raw | ConvertFrom-Json -AsHashtable
    Check ($generated.networking.allowedIpRanges[0] -eq 'AzureFrontDoor.Backend' -and
        $generated.forwardingGateway.requiredHeaders.'X-Azure-FDID' -eq $script:State.outputs.frontDoorId -and
        $generated.forwardingGateway.allowedForwardedHosts[0] -eq $script:State.outputs.gatewayHost) 'Generated SWA origin restrictions missing.'
    Check (-not $generated.ContainsKey('navigationFallback') -and -not $generated.ContainsKey('platform')) 'SWA fallback/API linkage must be absent.'
    $nativePage = [IO.File]::ReadAllText((Join-Path $scratch 'browser-cross-origin.html'))
    Check ($nativePage.Contains("https://$($script:State.outputs.gatewayHost)/api/proof/action") -and
        -not $nativePage.Contains('__GATEWAY_ORIGIN__') -and
        -not (Test-Path -LiteralPath (Join-Path $scratch 'static-bundle\cross-origin.html'))) 'Native form must be bound to the gateway, outside the hosted same-origin bundle.'
    foreach ($file in Get-ChildItem -LiteralPath $scratch -File -Recurse) {
        Check (-not (Get-Content -LiteralPath $file.FullName -Raw).Contains('OFFLINE-NOT-A-CREDENTIAL')) 'Publishing token leaked into local bundle.'
    }
} finally {
    if (Test-Path -LiteralPath $scratch) { Remove-Item -LiteralPath $scratch -Recurse -Force }
    $offlineRoot = Join-Path $script:PackageRoot '.offline'
    if ((Test-Path -LiteralPath $offlineRoot) -and @(Get-ChildItem -LiteralPath $offlineRoot -Force).Count -eq 0) {
        Remove-Item -LiteralPath $offlineRoot
    }
}
Write-Host "PowerShell offline mocked guards: $script:checks passed; zero Azure/Entra commands."
