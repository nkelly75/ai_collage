function Verify-Gate {
    param([int]$Gate)
    if ($Gate -eq 1) {
        $health = Invoke-Fixture $Gate $script:State.outputs.appHost '/api/proof/health'
        if ($health.status -ne 200 -or $health.contentType -notmatch '^application/json' -or $health.bytes -gt 256 -or -not $health.noStore) {
            throw 'Constant readiness fixture failed. No automatic retry.'
        }
        foreach ($path in @('/api/proof/identity','/api/proof/data')) {
            $result = Invoke-Fixture $Gate $script:State.outputs.appHost $path
            if ($result.status -ne 401 -or $result.contentType -notmatch '^application/json') { throw 'Gate1 private identity rejection failed.' }
        }
        return
    }
    $hostName = if ($Gate -eq 3) { $script:State.outputs.gatewayHost } else { $script:State.outputs.appHost }
    foreach ($path in @('/api/proof/health','/api/proof/identity')) {
        $result = Invoke-Fixture $Gate $hostName $path
        if ($result.status -ne 401) { throw 'Unauthenticated platform 401 not established.' }
    }
    $forged = @{
        auth_typ = 'aad'; name_typ = 'name'; role_typ = 'roles'
        claims = @(@{ typ = 'tid'; val = $script:Target.tenantId }, @{ typ = 'oid'; val = $script:Target.mainUserId })
    } | ConvertTo-Json -Depth 10 -Compress
    $spoof = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($forged))
    $result = Invoke-Fixture $Gate $hostName '/api/proof/identity' 'GET' @{
        'X-MS-CLIENT-PRINCIPAL' = $spoof; 'X-MS-CLIENT-PRINCIPAL-ID' = $script:Target.mainUserId
    }
    if ($result.status -ne 401) { throw 'Actual platform boundary accepted/changed forged unauthenticated headers.' }
    if ($Gate -eq 3) {
        foreach ($origin in @($script:State.outputs.appHost,$script:State.outputs.swaHost)) {
            $result = Invoke-Fixture $Gate $origin '/api/proof/health' 'GET' @{
                'X-Azure-FDID' = $script:State.outputs.frontDoorId
                'X-Forwarded-Host' = $script:State.outputs.gatewayHost
                'X-MS-CLIENT-PRINCIPAL' = $spoof
            }
            if ($result.status -ne 403) { throw 'Direct origin not denied, even with copied gateway/principal headers.' }
        }
    }
    Write-Host 'Unauthenticated checks observed only. Refresh allowance is reserved for the human canonical gateway-denial check, not anonymous 401s.'
}

function Assert-TeardownPreview {
    if (-not $script:State.ContainsKey('teardownPreview') -or
        [DateTime]::UtcNow - (ConvertTo-ProofUtc $script:State.teardownPreview.utc) -gt [TimeSpan]::FromMinutes(30) -or
        ($script:State.teardownPreview.inventory -join '|') -cne ($script:State.ownedIds -join '|')) {
        throw 'Fresh exact PreviewTeardown required before cleanup confirmation.'
    }
}

function Accept-Gate {
    param([int]$Gate, [string]$Path, [string]$Acknowledgement)
    if ($script:State.accepted.ContainsKey([string]$Gate)) { throw 'Gate already accepted; do not overwrite its evidence.' }
    if ($Acknowledgement -cne $script:Target.resourceGroup -or -not $Path) { throw 'Explicit evidence file and group acknowledgement required.' }
    $fullPath = [IO.Path]::GetFullPath($Path)
    if ($fullPath.StartsWith($script:RepositoryRoot,[StringComparison]::OrdinalIgnoreCase)) { throw 'Evidence must remain outside tracked repository.' }
    $evidence = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable
    $criteria = @{
        1 = @('startup','identityStorage','scale','republishRestart','privateRejects','chargesRetention')
        2 = @('secretlessBootstrap','directCallback','mainAndGuest','unauthenticated401','unadmitted403',
            'forgedHeaders','csrf','logout','restart','expiryRemoval','sessionExpiry','refreshBounded','chargesRetention')
        3 = @('gatewayCallbackOnly','forwarding','privateImagesDownloads','noCache','directOriginDenied','csrf',
            'delay60','logoutExpiry','assignmentRemovalFreshSignin','refreshDenied','refreshAliases','restart','twoWorkers','singleWorkerLimit','chargesRetention')
    }
    $fields = @('runId','gate','packageHash','criteria','observations')
    if ($Gate -ge 2) { $fields += 'schema' }
    if ($evidence.Count -ne $fields.Count -or @($fields | Where-Object { -not $evidence.ContainsKey($_) }).Count -or
        $evidence.runId -ne $script:State.runId -or $evidence.gate -ne $Gate -or $evidence.packageHash -ne $script:State.packageHash) {
        throw 'Evidence must identify this exact gate/run/package.'
    }
    if ($Gate -ge 2 -and $evidence.schema -ne 2) { throw 'Unsupported gate 2/3 evidence version; schema 2 is required. Do not reinterpret archived evidence.' }
    if ($evidence.criteria.Count -ne $criteria[$Gate].Count) { throw 'Gate evidence criteria incomplete/unexpected.' }
    $notTested = if ($Gate -eq 2) { @('unadmitted403','logout','restart','expiryRemoval') }
        elseif ($Gate -eq 3) { @('assignmentRemovalFreshSignin','refreshAliases','restart') } else { @() }
    foreach ($key in $criteria[$Gate]) {
        if (-not $evidence.criteria.ContainsKey($key)) { throw 'Required gate criterion missing.' }
        if ($key -in $notTested) {
            if ($evidence.criteria[$key] -ne 'not-tested') { throw "Criterion $key must honestly remain not-tested under the approved limited scope." }
            continue
        }
        if ($Gate -eq 3 -and $key -eq 'twoWorkers') {
            if ($evidence.criteria[$key] -ne 'skipped') { throw 'Two-worker experiments are skipped, not passed.' }
            continue
        }
        if ($Gate -eq 2 -and $key -eq 'refreshBounded') {
            if ($evidence.criteria[$key] -ne 'pending-gate3') { throw 'Gateway refresh is still pending at gate 2.' }
            continue
        }
        if ($evidence.criteria[$key] -ne 'passed') { throw "Criterion $key is not passed. Do not claim acceptance." }
    }
    # Only deliberately typed safe summaries; freeform text/HAR/screenshots/raw
    # claims/cookies/tokens cannot be copied into the proof manifest.
    $allowed = if ($Gate -eq 1) {
        @('cookieSecure','cookieHttpOnly','cookieSameSite','cookieLifetimeSeconds','expiryOriginalBounded',
            'freshRemovedSigninDenied','distinctHashedWorkers','delaySeconds','refreshDenied','noPrivateUiRetained','sessionRestartVerified','functionsHostMajor')
    } else {
        @('cookieSecure','cookieHttpOnly','cookieSameSite','configuredCookieLifetimeSeconds','sessionExpiryObserved',
            'guestExpiryAfterIdentitySeconds','mainExpiryAfterIdentitySeconds','crossOriginHttpStatus',
            'delaySeconds','refreshDenied','noPrivateUiRetained','functionsHostMajor')
    }
    foreach ($key in $evidence.observations.Keys) {
        if ($key -notin $allowed) { throw 'Unexpected observation field; retain no secrets/claims/cookies.' }
        $value = $evidence.observations[$key]
        if ($Gate -ge 2) {
            $booleanFields = @('cookieSecure','cookieHttpOnly','sessionExpiryObserved','refreshDenied','noPrivateUiRetained')
            if (($key -in $booleanFields -and $value -isnot [bool]) -or
                ($key -eq 'cookieSameSite' -and $value -notin @('Lax','Strict','None')) -or
                ($key -notin ($booleanFields + @('cookieSameSite')) -and
                    (($value -isnot [long] -and $value -isnot [int]) -or $value -lt 0))) {
                throw 'Schema 2 observation types must match their fields; do not coerce values into passes.'
            }
        }
        if ($value -isnot [bool] -and $value -isnot [long] -and $value -isnot [int] -and $value -notin @('Lax','Strict','None')) {
            throw 'Only boolean/numeric/SameSite observations are accepted.'
        }
    }
    foreach ($required in @('Apply','Readback','Verify')) {
        if (-not @($script:State.operations | Where-Object { $_.gate -eq $Gate -and $_.action -eq $required -and $_.status -in @('passed','succeeded') }).Count) {
            throw "Successful $required record required before acceptance."
        }
        if (-not $script:State.ContainsKey('hostRuntimeEvidence') -or
            $script:State.hostRuntimeEvidence.source -ne 'user-reviewed-host-metadata' -or
            -not $evidence.observations.ContainsKey('functionsHostMajor') -or $evidence.observations.functionsHostMajor -ne 4) {
            throw 'Actual user-reviewed Functions host v4 metadata and observed major required before gate acceptance.'
        }
        Assert-FunctionsHostVersion $script:State.hostRuntimeEvidence.version
    }
    if ($Gate -eq 1 -and (@($script:State.operations | Where-Object { $_.gate -eq 1 -and $_.action -eq 'Publish' -and $_.status -eq 'succeeded' }).Count -lt 2 -or
        -not @($script:State.operations | Where-Object { $_.gate -eq 1 -and $_.action -eq 'Restart' -and $_.status -eq 'succeeded' }).Count)) {
        throw 'Gate1 requires explicit publish, republish and restart.'
    }
    if ($Gate -eq 2) {
        foreach ($key in @('cookieSecure','cookieHttpOnly','sessionExpiryObserved')) {
            if (-not $evidence.observations.ContainsKey($key) -or $evidence.observations[$key] -ne $true) { throw "Observed $key required." }
        }
        if ($evidence.observations.configuredCookieLifetimeSeconds -ne 300 -or
            $evidence.observations.crossOriginHttpStatus -ne 403) { throw 'Configured lifetime and observed cross-origin 403 required.' }
    }
    if ($Gate -eq 3) {
        $readback = @($script:State.operations | Where-Object { $_.gate -eq 3 -and $_.action -eq 'Readback' -and $_.status -eq 'passed' })
        if (-not $script:State.ContainsKey('finalized') -or -not $script:State.finalized -or
            $readback.Count -eq 0 -or $readback[-1].details.maximum -ne 1 -or
            $evidence.observations.delaySeconds -lt 60 -or $evidence.observations.crossOriginHttpStatus -ne 403 -or
            $evidence.observations.refreshDenied -ne $true -or $evidence.observations.sessionExpiryObserved -ne $true -or
            $evidence.observations.noPrivateUiRetained -ne $true) { throw 'Gate3 single-worker/delay/final/session observations incomplete.' }
    }
    $script:State.accepted[[string]$Gate] = @{
        utc = [DateTime]::UtcNow.ToString('o'); evidence = $evidence
        evidenceHash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    }
    Save-State
    Write-Host "Gate $Gate evidence explicitly accepted. No next gate is started."
}
