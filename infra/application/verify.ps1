#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'prod.json'),
    [switch]$Cloud
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Read-AppConfig $ConfigFile
if (-not $Cloud) { throw 'HTTP verification is live service use; explicit Cloud authorization required.' }
Assert-CloudTarget $config
$outputs = Get-AppDeployment $config
$handler = [Net.Http.HttpClientHandler]::new()
$handler.AllowAutoRedirect = $false
$handler.UseCookies = $false
$client = [Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromSeconds(120)
$client.MaxResponseContentBufferSize = 1MB
function Check-Response([string]$Url, [int[]]$Allowed, [switch]$Forged, [switch]$Shell) {
    $request = [Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get, $Url)
    if ($Forged) {
        $null = $request.Headers.TryAddWithoutValidation('X-MS-CLIENT-PRINCIPAL','not-a-principal')
        $null = $request.Headers.TryAddWithoutValidation('X-Azure-FDID',$outputs.frontDoorId)
        $null = $request.Headers.TryAddWithoutValidation('X-Forwarded-Host',$outputs.gatewayHost)
    }
    $response = $null
    try {
        $response = $client.SendAsync($request).GetAwaiter().GetResult()
        $status = [int]$response.StatusCode
        if ($status -notin $Allowed) { throw "Unexpected HTTP $status at $Url; no retry." }
        if ($Shell) {
            $body = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            if ($body -notmatch '<div id="root">') { throw 'Gateway did not serve the built application shell.' }
        }
        Write-Host "HTTP $status $Url"
    } finally {
        if ($response) { $response.Dispose() }
        $request.Dispose()
    }
}
try {
    Check-Response "https://$($outputs.gatewayHost)/" @(200) -Shell
    Check-Response "https://$($outputs.gatewayHost)/api/session" @(401,403) -Forged
    Check-Response "https://$($outputs.appHost)/api/session" @(401,403) -Forged
    Check-Response "https://$($outputs.swaHost)/" @(403)
    Check-Response "https://$($outputs.gatewayHost)/assets/020c-missing.js" @(404)
    Write-Host 'Anonymous boundaries passed; authenticated main/guest ownership and browser acceptance remain user-led.'
} finally { $client.Dispose() }
