#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [string]$PackageDirectory,
    [switch]$Cloud,
    [ValidateSet('Both','Functions','Web')][string]$Target = 'Both'
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if (-not $Cloud) {
    if ($PackageDirectory) { throw 'Offline build creates a new package; do not supply PackageDirectory.' }
    $package = Join-Path $PSScriptRoot ('.artifacts\build-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $package
    $null = & (Join-Path $PSScriptRoot 'package.ps1') -OutputDirectory (Join-Path $package 'functions')
    $root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
    $before = @{}
    try {
        foreach ($key in @('VITE_APP_MODE','VITE_API_BASE_URL','VITE_BLOB_ORIGIN')) { $before[$key] = [Environment]::GetEnvironmentVariable($key,'Process') }
        $env:VITE_APP_MODE = 'Hosted'
        $env:VITE_BLOB_ORIGIN = "https://$($config.dataStorageName).blob.core.windows.net"
        Remove-Item Env:VITE_API_BASE_URL -ErrorAction SilentlyContinue
        $null = Invoke-AppTool 'npm.exe' @('run','build','--','--outDir',(Join-Path $package 'static')) (Join-Path $root 'web')
    } finally {
        foreach ($key in $before.Keys) { [Environment]::SetEnvironmentVariable($key,$before[$key],'Process') }
    }
    Write-Host "Built Hosted UI and Functions source at $package. Remote Linux dependency installation happens only during authorized publishing."
    return $package
}
if (-not $PackageDirectory) { throw 'Cloud publishing requires an explicitly reviewed PackageDirectory from the offline build.' }
$package = (Resolve-Path -LiteralPath $PackageDirectory).Path
if (-not (Test-Path -LiteralPath (Join-Path $package 'functions\host.json')) -or
    -not (Test-Path -LiteralPath (Join-Path $package 'static\index.html'))) { throw 'Missing reviewed build artifacts.' }
if ($Target -in @('Both','Functions')) {
    $null = Get-Command 'func.exe' -CommandType Application -ErrorAction Stop
    $pythonExecutable = (Get-Command 'python.exe' -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
}
if ($Target -in @('Both','Web')) {
    $entry = Join-Path $PSScriptRoot 'node_modules\@azure\static-web-apps-cli\dist\cli\bin.js'
    if (-not (Test-Path -LiteralPath $entry)) { throw 'Install the pinned local SWA CLI separately with approval; no automatic install.' }
    $null = Get-Command 'node.exe' -CommandType Application -ErrorAction Stop
}
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
# Require final configuration/readback before sending application packages.
& (Join-Path $PSScriptRoot 'readback.ps1') -ConfigFile $ConfigFile -Cloud
if (-not $PSCmdlet.ShouldProcess($config.resourceGroup, "Publish $Target from $package")) { return }
if ($Target -in @('Both','Functions')) {
    $pythonSetting = 'languageWorkers:python:defaultExecutablePath'
    $oldPython = [Environment]::GetEnvironmentVariable($pythonSetting,'Process')
    try {
        # Avoid Core Tools probing Windows Store aliases concurrently.
        [Environment]::SetEnvironmentVariable($pythonSetting,$pythonExecutable,'Process')
        $null = Invoke-AppTool 'func.exe' @('azure','functionapp','publish',"$($config.namePrefix)-api",
            '--subscription',$config.subscriptionId,'--python','--build','remote') (Join-Path $package 'functions')
    } finally {
        [Environment]::SetEnvironmentVariable($pythonSetting,$oldPython,'Process')
    }
}
if ($Target -in @('Both','Web')) {
    $static = Join-Path $package 'static'
    $staticConfig = @{
        networking = @{ allowedIpRanges = @('AzureFrontDoor.Backend') }
        forwardingGateway = @{
            requiredHeaders = @{ 'X-Azure-FDID' = $outputs.frontDoorId }
            allowedForwardedHosts = @($outputs.gatewayHost)
        }
        routes = @(@{ route='/api/*'; statusCode=404 }, @{ route='/.auth/*'; statusCode=404 })
        navigationFallback = @{
            rewrite = '/index.html'
            exclude = @('/api','/api/*','/.auth','/.auth/*','/assets/*','/*.{js,css,json,png,jpg,jpeg,svg,ico,woff,woff2,txt,map}')
        }
        globalHeaders = @{
            'Cache-Control'='no-store'; 'X-Content-Type-Options'='nosniff'
            'Content-Security-Policy'="default-src 'self'; img-src 'self' blob: data: https://$($config.dataStorageName).blob.core.windows.net; script-src 'self'; style-src 'self' 'unsafe-inline'; connect-src 'self' https://$($config.dataStorageName).blob.core.windows.net; base-uri 'none'; frame-ancestors 'none'; form-action 'self'"
        }
    }
    $staticConfig | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath (Join-Path $static 'staticwebapp.config.json') -Encoding utf8NoBOM
    $oldToken = [Environment]::GetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN','Process')
    try {
        $secrets = Invoke-AppRest $config POST "https://management.azure.com$($outputs.swaId)/listSecrets?api-version=2023-12-01" -Sensitive
        if (-not $secrets.properties.apiKey) { throw 'Publishing token unavailable; no fallback.' }
        $env:SWA_CLI_DEPLOYMENT_TOKEN = $secrets.properties.apiKey
        $null = Invoke-AppTool 'node.exe' @($entry,'deploy',$static,'--env','production',
            '--swa-config-location',$static,'--no-use-keychain') $PSScriptRoot -Sensitive
    } finally {
        [Environment]::SetEnvironmentVariable('SWA_CLI_DEPLOYMENT_TOKEN',$oldToken,'Process')
        $secrets = $null
    }
}
Write-Host 'Publishing completed. Verify actual gateway routes and user workflows; publishing success is not acceptance.'
