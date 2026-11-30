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
    stage = 0; accepted = @{}; approvals = @{}; ownedIds = @(); outputs = @{}; operations = @()
    counters = @{ automated = @{ '1' = 0; '2' = 0; '3' = 0 }; human = 0; signin = 0; refresh = 0; delay = 0 }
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
Check ($publish -match 'No download/install/fallback to SWA CLI' -and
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
function Invoke-Az {
    param([string[]]$Arguments)
    if ($Arguments[0] -eq 'provider') { return @{ registrationState = 'Registered' } }
    if ($Arguments[1] -eq 'list-flexconsumption-locations') {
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
Remove-Item Function:\Get-Content
Remove-Item Function:\Get-FileHash

# Publishing failure: real local bundle generation, MOCK cloud/process calls.
# Scratch is inside this isolated package, removed in finally; no token file.
$scratch = Join-Path $script:PackageRoot ".offline\publisher-$([guid]::NewGuid().ToString('N'))"
$script:Target.stateDirectory = $scratch
$script:Target.slug = 'abcdef123456'
$script:State.outputs.gatewayHost = 'offline-proof.azurefd.net'
$script:State.outputs.frontDoorId = '11111111-1111-1111-1111-111111111111'
$script:publisherCalls = 0
function Invoke-Az { param([string[]]$Arguments); return @{ properties = @{ apiKey = 'OFFLINE-NOT-A-CREDENTIAL' } } }
function Invoke-ProcessSafe {
    param([string]$File,[string[]]$Arguments,[string]$WorkingDirectory)
    $script:publisherCalls++
    Check ($Arguments.Count -eq 0) 'Publishing client must receive zero command arguments.'
    Check ([Environment]::GetEnvironmentVariable('DEPLOYMENT_TOKEN','Process') -eq 'OFFLINE-NOT-A-CREDENTIAL') 'Publishing token must be process environment only.'
    throw 'OFFLINE simulated publisher failure; raw stdout/stderr suppressed.'
}
try {
    $localExe = Join-Path $script:RepositoryRoot 'api\.venv\Scripts\python.exe'
    $localHash = (Get-FileHash -LiteralPath $localExe -Algorithm SHA256).Hash
    Reject { Publish-Static $localExe $localHash }
    Check ($script:publisherCalls -eq 1) 'Mock publisher dispatch missing.'
    Check ([string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable('DEPLOYMENT_TOKEN','Process'))) 'Native token survived publisher failure.'
    Check ([string]::IsNullOrEmpty([Environment]::GetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN','Process'))) 'SWA token survived publisher failure.'
    $generated = Get-Content -LiteralPath (Join-Path $scratch 'static-bundle\staticwebapp.config.json') -Raw | ConvertFrom-Json -AsHashtable
    Check ($generated.networking.allowedIpRanges[0] -eq 'AzureFrontDoor.Backend' -and
        $generated.forwardingGateway.requiredHeaders.'X-Azure-FDID' -eq $script:State.outputs.frontDoorId -and
        $generated.forwardingGateway.allowedForwardedHosts[0] -eq $script:State.outputs.gatewayHost) 'Generated SWA origin restrictions missing.'
    Check (-not $generated.ContainsKey('navigationFallback') -and -not $generated.ContainsKey('platform')) 'SWA fallback/API linkage must be absent.'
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
