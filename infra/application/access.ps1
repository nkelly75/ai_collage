#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$ExcludeGuest,
    [string]$GuestUserId
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if ($ExcludeGuest) {
    Assert-Id $GuestUserId 'GuestUserId'
    if ($GuestUserId -notin $config.guestUserIds) { throw 'GuestUserId must identify one configured guest.' }
} elseif ($GuestUserId) { throw 'GuestUserId is only used with ExcludeGuest.' }
if (-not $Cloud) { throw 'Backend admission update requires Cloud and authorized temporary testing.' }
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$url = "https://management.azure.com$($outputs.appId)/config/appsettings"
$settings = Invoke-AppRest $config POST "$url/list?api-version=2022-03-01" -Sensitive
$expectedLive = if ($config.liveModelsEnabled) { '1' } else { '0' }
if ($settings.properties.AI_COLLAGE_MODE -cne 'Hosted' -or $settings.properties.AI_COLLAGE_LIVE -cne $expectedLive) {
    throw 'Unexpected execution configuration; no admission update.'
}
$ids = (@($config.mainUserId) + @($config.guestUserIds | Where-Object { -not $ExcludeGuest -or $_ -ne $GuestUserId })) -join ','
if ($PSCmdlet.ShouldProcess($outputs.appId, "Set backend allowlist to $ids (may recycle worker)")) {
    $settings.properties.AI_COLLAGE_APPROVED_IDS = $ids
    $null = Invoke-AppRest $config PUT "$url`?api-version=2022-03-01" @{ properties = $settings.properties } -Sensitive
    $readback = (Invoke-AppRest $config POST "$url/list?api-version=2022-03-01" -Sensitive).properties
    if ($readback.Count -ne $settings.properties.Count -or
        @($settings.properties.Keys | Where-Object { $readback[$_] -cne $settings.properties[$_] }).Count) {
        throw 'Application settings readback differs after admission update; inspect before retrying.'
    }
    Write-Host "Backend allowlist read back: $ids. Directory assignment unchanged. Restore without ExcludeGuest."
}
