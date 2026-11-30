Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:PackageRoot = $PSScriptRoot
$script:RepositoryRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..'))
$script:AzPath = 'C:\Program Files\Microsoft SDKs\Azure\CLI2\wbin\az.cmd'
$script:AzPython = 'C:\Program Files\Microsoft SDKs\Azure\CLI2\python.exe'
$script:BicepPath = 'C:\Users\nkell\.azure\bin\bicep.exe'

function Assert-Guid {
    param([string]$Value)
    $parsed = [guid]::Empty
    if (-not [guid]::TryParseExact($Value, 'D', [ref]$parsed) -or $parsed -eq [guid]::Empty) {
        throw 'An explicit nonzero canonical GUID is required.'
    }
}

function ConvertTo-ProofUtc {
    param([object]$Value)
    # ConvertFrom-Json may already have parsed ISO timestamps into DateTime.
    if ($Value -is [DateTime]) { return $Value.ToUniversalTime() }
    if ($Value -isnot [string]) { throw 'Proof timestamp must be an ISO date string or parsed DateTime.' }
    return [DateTime]::Parse($Value, [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime()
}

function Read-Target {
    param([string]$Path)
    $target = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable
    $expected = @('schema','subscriptionId','tenantId','mainUserId','guestUserId','operatorIpv4','slug','resourceGroup','stateDirectory')
    if ($target.Count -ne $expected.Count -or @($expected | Where-Object { -not $target.ContainsKey($_) }).Count) {
        throw 'Target fields must exactly match target.example.json.'
    }
    if ($target.schema -ne 1) { throw 'Unsupported target contract.' }
    foreach ($key in @('subscriptionId','tenantId','mainUserId','guestUserId')) { Assert-Guid $target[$key] }
    if ($target.mainUserId -eq $target.guestUserId) { throw 'Main and non-admin guest must be distinct.' }
    if ($target.slug -cnotmatch '^[a-f0-9]{12}$' -or $target.resourceGroup -cne "ai-collage-proof-020a-$($target.slug)") {
        throw 'Only the exact unique 020a proof group is permitted; dev/Foundry groups are forbidden.'
    }
    if ($target.operatorIpv4 -notmatch '^(\d{1,3}\.){3}\d{1,3}/(2[4-9]|3[0-2])$') {
        throw 'Explicit narrow IPv4 CIDR /24 through /32 required.'
    }
    $ip = [Net.IPAddress]::None
    if (-not [Net.IPAddress]::TryParse($target.operatorIpv4.Split('/')[0], [ref]$ip) -or
        $ip.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork) { throw 'Invalid IPv4.' }
    $octets = $ip.GetAddressBytes()
    if ($octets[0] -in @(0,10,127) -or $octets[0] -ge 224 -or
        ($octets[0] -eq 192 -and $octets[1] -in @(168,0)) -or
        ($octets[0] -eq 172 -and $octets[1] -ge 16 -and $octets[1] -le 31) -or
        ($octets[0] -eq 198 -and $octets[1] -eq 51) -or
        ($octets[0] -eq 203 -and $octets[1] -eq 0)) { throw 'Use a real public operator IPv4 range, not private/documentation space.' }
    if (-not [IO.Path]::IsPathFullyQualified($target.stateDirectory)) { throw 'State directory must be an absolute path outside the repository.' }
    $statePath = [IO.Path]::GetFullPath($target.stateDirectory).TrimEnd('\')
    if ($statePath.StartsWith($script:RepositoryRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Manifest/evidence/ledger cannot be stored in the repository.'
    }
    $cursor = $statePath
    while ($cursor) {
        if (Test-Path -LiteralPath $cursor) {
            if ((Get-Item -LiteralPath $cursor -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw 'Reparse-point state paths are forbidden.'
            }
        }
        $cursor = [IO.Path]::GetDirectoryName($cursor)
    }
    $target.stateDirectory = $statePath
    return $target
}

function Get-PackageHash {
    $lines = Get-ChildItem -LiteralPath $script:PackageRoot -File -Recurse |
        Where-Object { $_.FullName -notmatch '\\(__pycache__|\.offline|node_modules)\\' } |
        Sort-Object FullName | ForEach-Object {
            "$($_.FullName.Substring($script:PackageRoot.Length)):$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)"
        }
    return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes(($lines -join "`n"))))
}

function Save-State {
    $path = Join-Path $script:Target.stateDirectory 'manifest.json'
    $next = "$path.next"
    [IO.File]::WriteAllText($next, ($script:State | ConvertTo-Json -Depth 40), [Text.UTF8Encoding]::new($false))
    [IO.File]::Move($next, $path, $true)
}

function Open-State {
    param([hashtable]$Target, [switch]$Initialize, [string]$PreviousPackageHash)
    $script:Target = $Target
    [IO.Directory]::CreateDirectory($Target.stateDirectory) | Out-Null
    $script:StateLock = [IO.File]::Open((Join-Path $Target.stateDirectory 'operation.lock'),
        [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    $path = Join-Path $Target.stateDirectory 'manifest.json'
    if (-not (Test-Path -LiteralPath $path)) {
        if (-not $Initialize) { throw 'Run Init offline first.' }
        $script:State = @{
            schema = 1; runId = [guid]::NewGuid().ToString(); target = $Target; packageHash = Get-PackageHash
            stage = 0; approvals = @{}; accepted = @{}; evidence = @{}; operations = @()
            ownedIds = @(); outputs = @{}; directory = @{}; previews = @{}
            counters = @{ automated = @{ '1' = 0; '2' = 0; '3' = 0 }; human = 0; signin = 0; refresh = 0; delay = 0 }
        }
        Save-State
    } else {
        if ($Initialize) { throw 'Existing manifests cannot be reinitialized/reset.' }
        $script:State = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json -AsHashtable
        if ($script:State.schema -ne 1 -or
            @($Target.Keys | Where-Object { $script:State.target[$_] -cne $Target[$_] }).Count) {
            throw 'Manifest target mismatch; do not adopt or migrate another run.'
        }
        if ($script:State.packageHash -ne (Get-PackageHash)) {
            if ($PreviousPackageHash -notmatch '^[A-Fa-f0-9]{64}$' -or $PreviousPackageHash -cne $script:State.packageHash) {
                throw 'Package changed. Use explicit offline ReviewPackage with the previous hash after reviewing changes; accepted evidence is immutable.'
            }
        }
    }
}

function Review-Package {
    param([int]$Gate, [string]$PreviousPackageHash, [string]$Acknowledgement)
    if ($Acknowledgement -cne $script:Target.resourceGroup -or $Gate -ne $script:State.stage -or
        $PreviousPackageHash -cne $script:State.packageHash) { throw 'Package review requires the exact group, current stage and previous hash.' }
    $hash = Get-PackageHash
    if ($hash -eq $PreviousPackageHash) { throw 'No package change to review.' }
    $backup = "manifest.before-review-$($PreviousPackageHash.Substring(0,12)).json"
    $backupPath = Join-Path $script:Target.stateDirectory $backup
    if (Test-Path -LiteralPath $backupPath) { throw 'Package review snapshot already exists; inspect it before retrying.' }
    Copy-Item -LiteralPath (Join-Path $script:Target.stateDirectory 'manifest.json') -Destination $backupPath -ErrorAction Stop
    $script:State.packageHash = $hash
    if ($script:State.approvals.ContainsKey([string]$Gate)) {
        $script:State.approvals[[string]$Gate].packageHash = $hash
    }
    $script:State.previews.Remove([string]$Gate)
    $script:State.Remove('publisherPreflight')
    Add-Operation $Gate 'ReviewedPackageRepair' 'succeeded' @{
        fromHash = $PreviousPackageHash; toHash = $hash
        snapshot = $backup
        acceptedEvidencePreserved = $true; countersAndExpiryPreserved = $true
    }
    Write-Host "Offline package review recorded: $hash. No cloud call, allowance reset or retention extension."
}

function Assert-Stage {
    param([int]$Gate, [switch]$Mutation)
    if ($Gate -gt 1 -and -not $script:State.accepted.ContainsKey([string]($Gate - 1))) {
        throw 'Previous gate must have accepted evidence before this gate.'
    }
    if ($Mutation -and $script:State.accepted.ContainsKey([string]$Gate)) {
        throw 'Accepted gates cannot be replayed into later configuration.'
    }
    if ($Gate -lt $script:State.stage) { throw 'Earlier configuration cannot be replayed after advancing a stage.' }
}

function Assert-Cloud {
    param([bool]$Cloud, [bool]$Apply, [bool]$Mutation, [int]$Gate, [string]$Acknowledgement)
    if (-not $Cloud) { throw 'No cloud command dispatched. Explicit -Cloud is required even for reads/what-if.' }
    if ($Mutation -and (-not $Apply -or $Acknowledgement -cne $script:Target.resourceGroup)) {
        throw 'Mutations require -Apply and exact -Acknowledgement proof group.'
    }
    if (-not $script:State.approvals.ContainsKey([string]$Gate)) {
        throw 'Explicit offline Approve with USD10/24h review acknowledgement required for this gate.'
    }
}

function Add-Operation {
    param([int]$Gate, [string]$Action, [string]$Status, [hashtable]$Details = @{})
    $script:State.operations += @{
        id = [guid]::NewGuid().ToString(); utc = [DateTime]::UtcNow.ToString('o')
        gate = $Gate; action = $Action; status = $Status; details = $Details
    }
    Save-State
}

function Invoke-ProcessSafe {
    param([string]$File, [string[]]$Arguments, [string]$WorkingDirectory = $script:PackageRoot,
          [int]$TimeoutSeconds = 600, [string[]]$SensitiveValues = @())
    if (-not (Test-Path -LiteralPath $File)) { throw 'Required existing executable missing. No installation is performed.' }
    if (Get-Variable OperationClock -Scope Script -ErrorAction SilentlyContinue) {
        $remaining = 600 - [int]$script:OperationClock.Elapsed.TotalSeconds
        if ($remaining -le 0) { throw '600-second operation deadline reached; no retry.' }
        $TimeoutSeconds = [Math]::Min($TimeoutSeconds, $remaining)
    }
    $info = [Diagnostics.ProcessStartInfo]::new()
    if ([IO.Path]::GetExtension($File) -in @('.cmd','.bat')) {
        # cmd is necessary for the existing CLI wrappers; tokens never enter arguments.
        if (@($Arguments | Where-Object { $_ -match '["\r\n%&|<>^]' }).Count) {
            throw 'Unsafe wrapper argument. Use native executables for such arguments.'
        }
        $info.FileName = $env:ComSpec
        $info.Arguments = '/d /s /c ""' + $File + '" ' + (($Arguments | ForEach-Object { '"' + $_ + '"' }) -join ' ') + '"'
    } else {
        $info.FileName = $File
        foreach ($argument in $Arguments) { $info.ArgumentList.Add($argument) }
    }
    $info.WorkingDirectory = $WorkingDirectory
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.Environment['AZURE_CORE_COLLECT_TELEMETRY'] = 'no'
    $info.Environment['AZ_INSTALLER'] = 'MSI'
    $info.Environment['AZURE_EXTENSION_USE_DYNAMIC_INSTALL'] = 'no'
    $info.Environment['SWA_CLI_TELEMETRY'] = 'off'
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $info
    try {
        if (-not $process.Start()) { throw 'Executable did not start.' }
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $process.Kill($true)
            throw 'Operation deadline exceeded; inspect deployment state explicitly before repeating.'
        }
        $output = $stdout.GetAwaiter().GetResult()
        $errorOutput = $stderr.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) {
            $diagnostic = ''
            if ($SensitiveValues.Count) {
                $safe = $output + $errorOutput
                foreach ($value in $SensitiveValues) {
                    if ([string]::IsNullOrWhiteSpace($value)) { throw 'Empty diagnostic redaction value; raw output suppressed.' }
                    $safe = [regex]::Replace($safe,[regex]::Escape($value),'[REDACTED]',
                        [Text.RegularExpressions.RegexOptions]::IgnoreCase)
                }
                $safe = [regex]::Replace($safe,'https?://[^\s]+','[URL OMITTED]')
                $safe = [regex]::Replace($safe,'[A-Za-z0-9_+/=-]{40,}','[OPAQUE VALUE OMITTED]')
                $safe = [regex]::Replace($safe,'\x1b\[[0-9;]*m','')
                $lines = @($safe -split '\r?\n|\r' |
                    Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
                    Select-Object -Last 12 | ForEach-Object { $_.Substring(0,[Math]::Min(240,$_.Length)) })
                if ($lines.Count) { $diagnostic = ' Redacted publisher diagnostic: ' + ($lines -join ' ') }
            }
            throw "External operation failed ($([IO.Path]::GetFileName($File)), exit $($process.ExitCode)); raw stdout/stderr suppressed.$diagnostic"
        }
        return $output
    } finally { $process.Dispose() }
}

function Invoke-Az {
    param([string[]]$Arguments)
    # Every external cloud path passes Assert-Cloud in proof.ps1 first.
    $argsWithScope = $Arguments + @('--subscription', $script:Target.subscriptionId, '--only-show-errors', '--output', 'json')
    if (-not (Test-Path -LiteralPath $script:AzPath)) { throw 'Existing Azure CLI wrapper missing; no installation.' }
    # Use precisely the bundled interpreter named by az.cmd, bypassing cmd's
    # percent expansion for URL-encoded Graph queries. This is the same CLI.
    $text = Invoke-ProcessSafe $script:AzPython (@('-IBm','azure.cli') + $argsWithScope)
    if ([string]::IsNullOrWhiteSpace($text)) { return @{} }
    try { return ConvertFrom-Json -InputObject $text -AsHashtable }
    catch { throw 'Cloud operation returned an invalid JSON envelope; raw output suppressed.' }
}

function Invoke-Rest {
    param([string]$Method, [string]$Url, [object]$Body)
    if (-not ($Url.StartsWith("https://management.azure.com/subscriptions/$($script:Target.subscriptionId)/", [StringComparison]::OrdinalIgnoreCase) -or
        $Url.StartsWith('https://graph.microsoft.com/v1.0/', [StringComparison]::Ordinal))) { throw 'Unscoped cloud URL.' }
    $arguments = @('rest','--method',$Method,'--url',$Url)
    $bodyFile = Join-Path $script:Target.stateDirectory 'request-body.json'
    try {
        if ($null -ne $Body) {
            # Only configuration IDs/booleans, never credentials, enter this transient local file.
            [IO.File]::WriteAllText($bodyFile, ($Body | ConvertTo-Json -Depth 30 -Compress))
            $arguments += @('--body', "@$bodyFile", '--headers', 'Content-Type=application/json')
        }
        return Invoke-Az $arguments
    } finally {
        if (Test-Path -LiteralPath $bodyFile) { Remove-Item -LiteralPath $bodyFile }
    }
}

function Get-ArmUrl {
    param([string]$Id, [string]$Version = '2024-04-01')
    $prefix = "/subscriptions/$($script:Target.subscriptionId)/resourceGroups/$($script:Target.resourceGroup)/"
    if (-not $Id.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) { throw 'Resource outside proof boundary.' }
    return "https://management.azure.com${Id}?api-version=$Version"
}

function Assert-Account {
    $account = Invoke-Az @('account','show')
    if ($account.id -ne $script:Target.subscriptionId -or $account.tenantId -ne $script:Target.tenantId -or
        $account.state -ne 'Enabled' -or $account.user.type -ne 'user') {
        throw 'Already-signed-in target tenant/subscription user required. No login or subscription change is performed.'
    }
    $me = Invoke-Rest GET 'https://graph.microsoft.com/v1.0/me?$select=id' $null
    if ($me.id -ne $script:Target.mainUserId) { throw 'Signed-in operator must match explicit main user ID.' }
}

function Assert-OwnedInventory {
    $exists = Invoke-Az @('group','exists','--name',$script:Target.resourceGroup)
    if (-not $exists) {
        if ($script:State.ownedIds.Count) {
            if ($script:State.ContainsKey('teardownRequested')) {
                $script:State.teardownVerified = $true
                Save-State
            } else { throw 'Owned resource group disappeared; no implicit recreation.' }
        }
        return
    }
    $group = Invoke-Az @('group','show','--name',$script:Target.resourceGroup)
    if ($group.tags.proof -ne '020a' -or $group.tags.proofRun -ne $script:State.runId) {
        throw 'Existing group is not owned by this manifest. Adoption by name is forbidden.'
    }
    $resources = @(Invoke-Az @('resource','list','--resource-group',$script:Target.resourceGroup))
    foreach ($resource in $resources) {
        $topOwned = $resource.id -in $script:State.ownedIds
        $childOwned = $script:State.ContainsKey('allOwnedIds') -and $resource.id -in $script:State.allOwnedIds
        if (-not $topOwned -and -not $childOwned) { throw 'Unrelated/unmanifested resource present. Stop; never delete/adopt it.' }
        if ($topOwned -and ($resource.tags.proof -ne '020a' -or $resource.tags.proofRun -ne $script:State.runId)) {
            throw 'Top-level resource ownership tags mismatch.'
        }
    }
}

function Compile-Template {
    param([string]$Name, [hashtable]$Parameters)
    $template = Join-Path $script:Target.stateDirectory "$Name.template.json"
    $parameterFile = Join-Path $script:Target.stateDirectory "$Name.parameters.json"
    $null = Invoke-ProcessSafe $script:BicepPath @('build', (Join-Path $script:PackageRoot "bicep\$Name.bicep"), '--outfile', $template)
    $values = @{}
    foreach ($key in $Parameters.Keys) { $values[$key] = @{ value = $Parameters[$key] } }
    [IO.File]::WriteAllText($parameterFile, (@{
        '$schema' = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#'
        contentVersion = '1.0.0.0'; parameters = $values
    } | ConvertTo-Json -Depth 30))
    return @{ template = $template; parameters = $parameterFile }
}

function Get-Parameters {
    param([int]$Gate)
    switch ($Gate) {
        1 { return @{ slug = $script:Target.slug; runId = $script:State.runId; tenantId = $script:Target.tenantId
            approvedUserIds = @($script:Target.mainUserId,$script:Target.guestUserId); operatorIpv4 = $script:Target.operatorIpv4 } }
        2 {
            if (-not $script:State.directory.ContainsKey('clientId')) { throw 'Explicit ConfigureEntra must precede auth preview/apply.' }
            return @{ appName = "p020a-$($script:Target.slug)-func"; tenantId = $script:Target.tenantId
                clientId = $script:State.directory.clientId; approvedUserIds = @($script:Target.mainUserId,$script:Target.guestUserId)
                externalHost = $script:State.outputs.appHost; gateway = $false }
        }
        3 { return @{ slug = $script:Target.slug; runId = $script:State.runId; appHost = $script:State.outputs.appHost } }
    }
}

function Consume-Request {
    param([int]$Gate, [int]$Count = 1, [int]$Delayed = 0)
    $limits = @{ '1' = 20; '2' = 30; '3' = 60 }
    $key = [string]$Gate
    if ($Count -lt 1 -or $script:State.counters.automated[$key] + $Count -gt $limits[$key] -or
        $script:State.counters.delay + $Delayed -gt 4) { throw 'Request/delay allowance exhausted. No request dispatched.' }
    $script:State.counters.automated[$key] += $Count
    $script:State.counters.delay += $Delayed
    Save-State
}

function Assert-FixtureHost {
    param([string]$HostName, [hashtable]$Outputs)
    $confirmed = @(
        foreach ($key in @('appHost','gatewayHost','swaHost')) {
            if ($Outputs.ContainsKey($key) -and -not [string]::IsNullOrWhiteSpace($Outputs[$key])) { $Outputs[$key] }
        }
    )
    if ($HostName -notin $confirmed) { throw 'Fixture hostname is not a confirmed proof output.' }
}

function Invoke-Fixture {
    param([int]$Gate, [string]$HostName, [string]$Path, [string]$Method = 'GET', [hashtable]$Headers = @{}, [string]$Body)
    Assert-FixtureHost $HostName $script:State.outputs
    if ($Path -notmatch '^/(api/proof/|\.auth/refresh)' -or $Path.Contains('?')) { throw 'Unbounded/unapproved fixture path.' }
    Consume-Request $Gate
    $handler = [Net.Http.HttpClientHandler]::new()
    $handler.AllowAutoRedirect = $false
    $handler.UseCookies = $false
    $client = [Net.Http.HttpClient]::new($handler)
    $client.Timeout = [TimeSpan]::FromSeconds(150)
    $deadline = [Threading.CancellationTokenSource]::new([TimeSpan]::FromSeconds(150))
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($Method), "https://$HostName$Path")
    foreach ($key in $Headers.Keys) { $null = $request.Headers.TryAddWithoutValidation($key, $Headers[$key]) }
    if ($null -ne $Body) { $request.Content = [Net.Http.StringContent]::new($Body,[Text.Encoding]::UTF8,'application/json') }
    $watch = [Diagnostics.Stopwatch]::StartNew()
    try {
        $result = $client.SendAsync($request, [Net.Http.HttpCompletionOption]::ResponseHeadersRead, $deadline.Token).GetAwaiter().GetResult()
        try {
            $stream = $result.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
            $buffer = [byte[]]::new(65537)
            $size = 0
            while ($size -lt $buffer.Length) {
                $memory = [Memory[byte]]::new($buffer,$size,$buffer.Length - $size)
                $read = $stream.ReadAsync($memory,$deadline.Token).AsTask().GetAwaiter().GetResult()
                if ($read -eq 0) { break }
                $size += $read
            }
            if ($size -gt 65536) { throw 'Response exceeds proof size limit.' }
            $type = [string]$result.Content.Headers.ContentType
            if ($type -match '^application/json' -and $size -gt 16384) { throw 'JSON response exceeds 16 KiB.' }
            if ($Path -eq '/api/proof/health' -and [int]$result.StatusCode -eq 200) {
                $constant = [Text.Encoding]::UTF8.GetString($buffer,0,$size)
                if ($constant -cne '{"proof":"020a","ready":true}') { throw 'Readiness fixture is not the expected constant.' }
            }
            $cache = [string]$result.Headers.CacheControl
            $safe = @{ status = [int]$result.StatusCode; contentType = $type; bytes = $size
                milliseconds = $watch.ElapsedMilliseconds; noStore = $cache.Contains('no-store') }
            Add-Operation $Gate 'fixture' 'observed' $safe
            return $safe
        } finally { $result.Dispose() }
    } catch {
        Add-Operation $Gate 'fixture' 'failed'
        throw 'Fixture transport/size check failed; counted, no retry; response/errors not persisted.'
    } finally { $request.Dispose(); $client.Dispose(); $handler.Dispose(); $deadline.Dispose() }
}
