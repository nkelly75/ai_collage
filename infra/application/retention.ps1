#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud,
    [switch]$Apply
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if (-not $Cloud) { throw 'Retention readback/update requires explicit Cloud authorization.' }
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$url = "https://management.azure.com$($outputs.workspaceId)/tables"
$tables = Invoke-AppRest $config GET "$url`?api-version=2025-02-01"
if ($tables['nextLink']) { throw 'Unexpected paginated table inventory; inspect before modifying retention.' }
$names = @('AppTraces','AppRequests','AppExceptions','AppDependencies','AppMetrics',
    'AppPerformanceCounters','AppEvents','AppAvailabilityResults','AzureDiagnostics')
$selected = @($tables.value | Where-Object { $_.name -in $names })
foreach ($name in @('AppTraces','AppRequests','AzureDiagnostics')) {
    if ($name -notin @($selected.name)) {
        throw "Telemetry table $name is not present yet. Verify real ingestion after a signed-in request; do not claim retention or replay mutations."
    }
}
foreach ($table in $selected) {
    $target = "$url/$($table.name)?api-version=2025-02-01"
    if ($Apply -and $PSCmdlet.ShouldProcess($table.name, "Set analytics AND total retention to $($config.logRetentionDays) days")) {
        $null = Invoke-AppRest $config PATCH $target @{
            properties = @{ retentionInDays = $config.logRetentionDays; totalRetentionInDays = $config.logRetentionDays }
        }
    }
    $actual = Invoke-AppRest $config GET $target
    if ($actual.properties.retentionInDays -ne $config.logRetentionDays -or
        $actual.properties.totalRetentionInDays -ne $config.logRetentionDays) {
        throw "Retention mismatch for $($table.name); review supported table settings and use Apply only when authorized. No longer-retention fallback."
    }
    Write-Host "$($table.name): analytics/total retention $($config.logRetentionDays) days."
}
Write-Host 'Present application/gateway table retention verified. Re-run if new telemetry tables appear; workspace bootstrap default is 30 days.'
