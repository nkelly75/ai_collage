#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$Apply
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if ($Apply -and -not $Cloud) { throw 'Apply requires explicit Cloud.' }
if (-not $Cloud) {
    Invoke-AppTemplate $config 'delivery' @{ config=$config; uiOrigin='https://offline.invalid' } -Group
    return
}
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$parameters = @{ config=$config; uiOrigin="https://$($outputs.gatewayHost)" }
$null = Invoke-AppTemplate $config 'delivery' $parameters -Mode Preview -Group | ConvertTo-Json -Depth 60 | Write-Host
if ($Apply -and $PSCmdlet.ShouldProcess($config.resourceGroup, 'Apply exact Blob read CORS and workload Storage Blob Delegator role only')) {
    $null = Invoke-AppTemplate $config 'delivery' $parameters -Mode Apply -Group
    Write-Host 'Image delivery policy applied. Run readback.ps1 -Cloud before publishing.'
}
