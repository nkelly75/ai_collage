#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$Source = (Join-Path $PSScriptRoot 'getting-started.md'),
    [string]$Output = (Join-Path $PSScriptRoot '.artifacts\Collage-studio-getting-started.pdf')
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$browser = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $browser) { throw 'Microsoft Edge is required; no browser or PDF dependency is installed automatically.' }
$sourcePath = (Resolve-Path -LiteralPath $Source).Path
$outputPath = [IO.Path]::GetFullPath($Output)
if ([IO.Path]::GetExtension($outputPath) -ine '.pdf' -or $outputPath -ieq $sourcePath) { throw 'Select a separate PDF output path.' }
$html = (ConvertFrom-Markdown -LiteralPath $sourcePath).Html
$temporary = Join-Path ([IO.Path]::GetTempPath()) "collage-guide-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $temporary
$null = New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($outputPath)) -Force
try {
    $page = Join-Path $temporary 'guide.html'
    $pdf = Join-Path $temporary 'guide.pdf'
    $document = @"
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Your first collage</title>
<style>
@page { size: A4; margin: 15mm 17mm; }
body { font: 10.5pt/1.4 "Segoe UI", Arial, sans-serif; color: #233044; max-width: 175mm; margin: auto; }
h1 { font-size: 25pt; color: #155e63; margin: 0 0 4pt; }
h2 { font-size: 14pt; color: #155e63; margin: 15pt 0 5pt; break-after: avoid; }
h2:nth-of-type(3) { break-before: page; margin-top: 0; }
p { margin: 6pt 0; } ul { margin: 5pt 0; padding-left: 17pt; }
li { margin: 4pt 0; } a { color: #075c92; overflow-wrap: anywhere; }
p, li { orphans: 3; widows: 3; }
</style></head><body>$html</body></html>
"@
    [IO.File]::WriteAllText($page, $document)
    $arguments = @('--headless', '--disable-gpu', '--no-first-run', '--disable-extensions',
        '--disable-background-networking', '--disable-component-update', '--disable-sync',
        '--proxy-server=http://127.0.0.1:9', '--proxy-bypass-list=<-loopback>',
        '--host-resolver-rules=MAP * ~NOTFOUND', '--no-pdf-header-footer',
        "--user-data-dir=$(Join-Path $temporary 'profile')", "--print-to-pdf=$pdf", ([uri]$page).AbsoluteUri)
    $messages = & $browser @arguments 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $pdf) -or (Get-Item -LiteralPath $pdf).Length -eq 0) {
        throw "Local PDF export failed: $messages"
    }
    Copy-Item -LiteralPath $pdf -Destination $outputPath
    Write-Host "PDF generated from $sourcePath"
    Write-Host "Output: $outputPath"
} finally {
    Remove-Item -LiteralPath $temporary -Recurse -Force
}
