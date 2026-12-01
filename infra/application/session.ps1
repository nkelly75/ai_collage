#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [ValidateSet(30,480)][int]$Minutes = 480,
    [switch]$Cloud,
    [switch]$Apply
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if (-not $config.directory.clientId) { throw 'Recorded permanent registration required.' }
Write-Host "Session override: $Minutes minutes; committed default remains 480. New sign-ins needed for expiry observation."
if ($Apply -and -not $Cloud) { throw 'Apply requires Cloud.' }
if (-not $Cloud) { Invoke-AppTemplate $config 'auth' @{}; return }
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$params = @{
    appName = "$($config.namePrefix)-api"; tenantId = $config.tenantId
    clientId = $config.directory.clientId; approvedUserIds = @($config.mainUserId) + $config.guestUserIds
    externalHost = $outputs.gatewayHost; sessionMinutes = $Minutes; configured = $true
}
$null = Invoke-AppTemplate $config 'auth' $params -Group -Mode Preview | ConvertTo-Json -Depth 40 | Write-Host
if ($Apply -and $PSCmdlet.ShouldProcess($outputs.appId, "Set fixed session lifetime to $Minutes minutes, refresh grace zero")) {
    $null = Invoke-AppTemplate $config 'auth' $params -Group -Mode Apply
    & (Join-Path $PSScriptRoot 'readback.ps1') -ConfigFile $ConfigFile -Cloud -SessionMinutes $Minutes
}
