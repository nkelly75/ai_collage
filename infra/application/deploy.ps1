#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$Apply,
    [switch]$Configure
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if ($Configure -and -not $config.directory.servicePrincipalId) { throw 'Configure requires the recorded permanent directory IDs.' }
if ($Apply -and -not $Cloud) { throw 'Apply requires explicit Cloud.' }
Write-Host "Plan: $($config.resourceGroup), $($config.location)/$($config.staticLocation), prefix $($config.namePrefix)."
Write-Host "Storage: $($config.hostStorageName), $($config.dataStorageName)/$($config.container)/$($config.namespace)."
Write-Host "Functions: Python 3.12, 2048 MiB, max1/concurrency16. Sessions: 480 minutes. Models: $(if ($config.liveModelsEnabled) { 'enabled' } else { 'disabled' })."
Write-Host "Monitoring: Application Insights + Log Analytics + scrubbed Front Door access logs; target table retention $($config.logRetentionDays) days after ingestion."
Write-Host "Only external grant: Cognitive Services OpenAI User at $($config.foundryResourceId)."
$configured = [bool]$config.directory.servicePrincipalId
$parameters = @{ config = $config; configured = $configured }
Write-Host "Ingress: $(if ($configured) { 'configured gateway-only' } else { 'closed bootstrap; no directory IDs yet' })."
if (-not $Cloud) {
    Invoke-AppTemplate $config 'main' $parameters
    return
}
Assert-CloudTarget $config
# Discovery/what-if are cloud operations too, and only occur after explicit Cloud.
$providers = Invoke-AppAz $config @('provider','list')
foreach ($name in @('Microsoft.Web','Microsoft.Storage','Microsoft.ManagedIdentity','Microsoft.Cdn','Microsoft.CognitiveServices','Microsoft.Insights','Microsoft.OperationalInsights')) {
    $provider = @($providers | Where-Object namespace -eq $name)
    if ($provider.Count -ne 1 -or $provider[0].registrationState -ne 'Registered') {
        throw "Provider $name is not registered. No automatic subscription-wide registration."
    }
}
$web = @($providers | Where-Object namespace -eq 'Microsoft.Web')[0]
$staticSites = @($web.resourceTypes | Where-Object resourceType -eq 'staticSites')
if ($staticSites.Count -ne 1 -or 'eastus2' -notin @($staticSites[0].locations | ForEach-Object { ($_ -replace '\s','').ToLowerInvariant() })) {
    throw 'SWA East US 2 availability not established; no region substitution.'
}
$foundry = Invoke-AppRest $config GET "https://management.azure.com$($config.foundryResourceId)?api-version=2023-05-01"
if ($foundry.id -ine $config.foundryResourceId -or $foundry.name -cne 'nkfoundry26') { throw 'Unexpected Foundry resource.' }
$model = Invoke-AppRest $config GET "https://management.azure.com$($config.foundryResourceId)/deployments/$($config.modelDeployment)?api-version=2023-05-01"
if ($model.name -cne $config.modelDeployment -or $model.properties.provisioningState -ne 'Succeeded') {
    throw 'Existing model deployment not ready; no model deployment created or changed.'
}
$null = Invoke-AppTemplate $config 'main' $parameters -Mode Preview | ConvertTo-Json -Depth 60 | Write-Host
if ($Apply -and $PSCmdlet.ShouldProcess($config.resourceGroup, 'Apply reviewed application infrastructure and scoped Foundry role')) {
    $null = Invoke-AppTemplate $config 'main' $parameters -Mode Apply
    Write-Host 'Deployment succeeded. Run readback.ps1 -Cloud; no packages were published.'
}
