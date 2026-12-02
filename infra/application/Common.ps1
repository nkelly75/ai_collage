Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function Assert-Keys([System.Collections.IDictionary]$Value, [string[]]$Names, [string]$Label) {
    if (@($Value.Keys).Count -ne $Names.Count -or @($Value.Keys | Where-Object { $_ -cnotin $Names }).Count) {
        throw "Unexpected or missing fields in $Label."
    }
}

function Assert-Id($Value, [string]$Label) {
    if ($Value -isnot [string] -or $Value -cnotmatch '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' -or
        $Value -eq [guid]::Empty.ToString()) { throw "Invalid canonical UUID: $Label." }
}

function Read-AppConfig([string]$Path) {
    $value = Get-Content -Raw -LiteralPath $Path | ConvertFrom-Json -AsHashtable
    Assert-Keys $value @('subscriptionId','tenantId','mainUserId','guestUserIds','resourceGroup','location',
        'staticLocation','namePrefix','hostStorageName','dataStorageName','container','namespace',
        'publisherIpv4Cidr','sessionMinutes','liveModelsEnabled','logRetentionDays','foundryResourceId','foundryEndpoint','modelDeployment','directory') 'config'
    if ($value.liveModelsEnabled -isnot [bool]) { throw 'liveModelsEnabled must be a boolean.' }
    foreach ($key in @('subscriptionId','tenantId','mainUserId')) { Assert-Id $value[$key] $key }
    if ($value.guestUserIds -isnot [array]) { throw 'guestUserIds must be an array.' }
    foreach ($id in $value.guestUserIds) { Assert-Id $id 'guestUserIds entry' }
    if ($value.mainUserId -in $value.guestUserIds -or
        @($value.guestUserIds | Select-Object -Unique).Count -ne $value.guestUserIds.Count) {
        throw 'Main and guest IDs must be distinct, with no duplicate guests.'
    }
    if ($value.resourceGroup -cne 'ai-collage-prod' -or $value.location -cne 'eastus' -or
        $value.staticLocation -cne 'eastus2' -or $value.sessionMinutes -isnot [long] -or
        $value.sessionMinutes -ne 480) { throw 'Expected the agreed production target, regions and 480-minute default.' }
    if ($value.logRetentionDays -isnot [long] -or $value.logRetentionDays -lt 4 -or $value.logRetentionDays -gt 30) {
        throw 'Log table retention must be an integer from 4 to 30 days.'
    }
    if ($value.namePrefix -cnotmatch '^[a-z][a-z0-9-]{2,30}[a-z0-9]$') { throw 'Invalid namePrefix.' }
    foreach ($name in @('hostStorageName','dataStorageName')) {
        if ($value[$name] -cnotmatch '^[a-z0-9]{3,24}$' -or $value[$name] -match '^p020a|^stclgdev') {
            throw "Invalid application storage name: $name."
        }
    }
    if ($value.hostStorageName -eq $value.dataStorageName) { throw 'Separate host and application accounts required.' }
    foreach ($name in @('container','namespace')) {
        if ($value[$name] -cnotmatch '^[a-z0-9](?:[a-z0-9-]{1,61}[a-z0-9])?$' -or $value[$name] -match '--') {
            throw "Invalid $name."
        }
    }
    $ip = $null
    if ($value.publisherIpv4Cidr -notmatch '^([^/]+)/32$' -or
        -not [Net.IPAddress]::TryParse($Matches[1], [ref]$ip) -or
        $ip.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork) { throw 'Publisher IPv4 /32 required.' }
    $resource = "^/subscriptions/$($value.subscriptionId)/resourceGroups/ai_nk_2026/providers/Microsoft.CognitiveServices/accounts/nkfoundry26$"
    if ($value.foundryResourceId -cnotmatch $resource -or
        $value.foundryEndpoint -cne 'https://nkfoundry26.openai.azure.com/openai/v1/' -or
        $value.modelDeployment -cne 'gpt-5.4-mini') { throw 'Only the recorded existing Foundry target is in scope.' }
    Assert-Keys $value.directory @('applicationObjectId','clientId','servicePrincipalId') 'directory'
    foreach ($key in $value.directory.Keys) {
        if ($null -ne $value.directory[$key]) { Assert-Id $value.directory[$key] "directory.$key" }
    }
    if ($value.directory.servicePrincipalId -and -not $value.directory.clientId) { throw 'Enterprise application needs registration IDs.' }
    if ([bool]$value.directory.applicationObjectId -ne [bool]$value.directory.clientId) { throw 'Registration IDs must be recorded together.' }
    return $value
}

function Invoke-AppTool {
    param([string]$File, [string[]]$Arguments, [string]$WorkingDirectory = $PSScriptRoot,
        [int]$TimeoutSeconds = 1800, [switch]$Sensitive)
    $executable = (Get-Command $File -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $executable
    if ([IO.Path]::GetExtension($executable) -in @('.cmd','.bat')) {
        $all = @($executable) + $Arguments
        if (@($all | Where-Object { $_ -match '["\r\n]' }).Count) { throw 'Unsafe batch command argument.' }
        $start.FileName = $env:ComSpec
        # Expand once from the child environment: encoded Graph URLs must not
        # become cmd.exe %variable% expressions. Disable delayed ! expansion too.
        $tokens = for ($index = 0; $index -lt $all.Count; $index++) {
            $name = "COLLAGE_PROCESS_ARG_$index"
            $start.Environment[$name] = $all[$index]
            '"%' + $name + '%"'
        }
        $start.Arguments = '/d /v:off /s /c "' + ($tokens -join ' ') + '"'
    } else {
        foreach ($arg in $Arguments) { $start.ArgumentList.Add($arg) }
    }
    $start.WorkingDirectory = $WorkingDirectory
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.Environment['AZURE_CORE_COLLECT_TELEMETRY'] = 'false'
    $process = [Diagnostics.Process]::Start($start)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $process.Kill($true)
            throw "Command $File timed out; inspect remote state before retrying."
        }
        $text = $stdout.GetAwaiter().GetResult()
        $errorText = $stderr.GetAwaiter().GetResult()
        if ($process.ExitCode -ne 0) {
            if ($Sensitive) { throw "Command $File failed ($($process.ExitCode)); sensitive output suppressed." }
            throw "Command $File failed ($($process.ExitCode)): $errorText $text"
        }
        if ($errorText -and -not $Sensitive) { Write-Host $errorText }
        return $text
    } finally { $process.Dispose() }
}

function Invoke-AppAz([hashtable]$Config, [string[]]$Arguments, [switch]$Sensitive) {
    $text = Invoke-AppTool 'az.cmd' ($Arguments + @('--subscription',$Config.subscriptionId,'--only-show-errors','--output','json')) -Sensitive:$Sensitive
    if ($text.Trim()) { return ConvertFrom-Json -InputObject $text -AsHashtable }
}

function Assert-CloudTarget([hashtable]$Config) {
    $account = Invoke-AppAz $Config @('account','show')
    if ($account.id -cne $Config.subscriptionId -or $account.tenantId -cne $Config.tenantId -or
        $account.state -ne 'Enabled') { throw 'Signed-in subscription/tenant differs from configuration.' }
    Write-Host "Target: $($Config.resourceGroup), subscription $($Config.subscriptionId), tenant $($Config.tenantId). Models: $(if ($Config.liveModelsEnabled) { 'enabled' } else { 'disabled' })."
}

function Invoke-AppRest([hashtable]$Config, [string]$Method, [string]$Url, $Body = $null, [switch]$Sensitive) {
    if ($Url -notlike 'https://graph.microsoft.com/v1.0/*' -and
        $Url -notlike "https://management.azure.com/subscriptions/$($Config.subscriptionId)/*") { throw 'Unexpected REST target.' }
    $args = @('rest','--method',$Method,'--url',$Url)
    $file = $null
    try {
        if ($null -ne $Body) {
            $file = [IO.Path]::GetTempFileName()
            [IO.File]::WriteAllText($file, ($Body | ConvertTo-Json -Depth 40))
            $args += @('--body',"@$file",'--headers','Content-Type=application/json')
        }
        return Invoke-AppAz $Config $args -Sensitive:$Sensitive
    } finally { if ($file) { Remove-Item -LiteralPath $file } }
}

function Get-AppDeployment([hashtable]$Config) {
    $deployment = Invoke-AppAz $Config @('deployment','sub','show','--name','ai-collage-prod')
    if ($deployment.properties.provisioningState -ne 'Succeeded') {
        throw 'Deployment is not successful; inspect partial ARM operations before repair.'
    }
    $result = @{}
    foreach ($key in $deployment.properties.outputs.Keys) { $result[$key] = $deployment.properties.outputs[$key].value }
    $base = "/subscriptions/$($Config.subscriptionId)/resourceGroups/$($Config.resourceGroup)/providers/"
    foreach ($key in @('appId','swaId','profileId','authIdentityId','workloadIdentityId','workspaceId','insightsId')) {
        if (-not $result.ContainsKey($key) -or -not $result[$key].StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Unexpected deployment output $key."
        }
    }
    if ($result.appHost -cnotmatch '^[a-z0-9.-]+\.azurewebsites\.net$' -or
        $result.gatewayHost -cnotmatch '^[a-z0-9.-]+\.azurefd\.net$' -or
        $result.swaHost -cnotmatch '^[a-z0-9.-]+\.azurestaticapps\.net$') { throw 'Unexpected deployment hostnames.' }
    Assert-Id $result.frontDoorId 'frontDoorId'
    return $result
}

function Get-AppCompiler {
    $command = Get-Command bicep.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    $path = Join-Path $env:USERPROFILE '.azure\bin\bicep.exe'
    if (-not (Test-Path -LiteralPath $path)) { throw 'Install Bicep separately with approval; no automatic download.' }
    return $path
}

function Invoke-AppTemplate {
    param([hashtable]$Config, [string]$Template, [hashtable]$Parameters,
        [ValidateSet('Offline','Preview','Apply')][string]$Mode = 'Offline', [switch]$Group)
    $temporary = Join-Path ([IO.Path]::GetTempPath()) ("collage-bicep-" + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $temporary
    try {
        $compiled = Join-Path $temporary 'template.json'
        $null = Invoke-AppTool (Get-AppCompiler) @('build',(Join-Path $PSScriptRoot "bicep\$Template.bicep"),'--outfile',$compiled,'--no-restore')
        if ($Mode -eq 'Offline') { Write-Host "Compiled $Template offline."; return }
        $params = @{ '$schema' = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#'; contentVersion = '1.0.0.0'; parameters = @{} }
        foreach ($key in $Parameters.Keys) { $params.parameters[$key] = @{ value = $Parameters[$key] } }
        $parameterFile = Join-Path $temporary 'parameters.json'
        [IO.File]::WriteAllText($parameterFile, ($params | ConvertTo-Json -Depth 40))
        $scope = if ($Group) { 'group' } else { 'sub' }
        $operation = if ($Mode -eq 'Preview') { 'what-if' } else { 'create' }
        $args = @('deployment',$scope,$operation,'--name',$(if ($Group) { "collage-$Template" } else { 'ai-collage-prod' }),
            '--template-file',$compiled,'--parameters',"@$parameterFile")
        if ($Mode -eq 'Preview') { $args += '--no-pretty-print' }
        if ($Group) { $args += @('--resource-group',$Config.resourceGroup) } else { $args += @('--location',$Config.location) }
        $result = Invoke-AppAz $Config $args
        if ($Mode -eq 'Apply' -and $result.properties.provisioningState -ne 'Succeeded') {
            throw 'Deployment did not succeed. Inspect deployment operations; no automatic replay.'
        }
        return $result
    } finally {
        foreach ($name in @('template.json','parameters.json')) {
            $path = Join-Path $temporary $name
            if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path }
        }
        Remove-Item -LiteralPath $temporary
    }
}
