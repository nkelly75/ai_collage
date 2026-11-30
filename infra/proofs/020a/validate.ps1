[CmdletBinding()]
param(
    [string]$Bicep = 'C:\Users\nkell\.azure\bin\bicep.exe',
    [string]$Python = (Join-Path $PSScriptRoot '..\..\..\api\.venv\Scripts\python.exe'),
    [string]$Node = 'C:\dev\tools\nvm\.nodejs\node.exe'
)
$ErrorActionPreference = 'Stop'
foreach ($path in @($Bicep,$Python,$Node)) {
    if (-not (Test-Path -LiteralPath $path)) { throw "Existing offline tool missing: $path. No installation is performed." }
}
$previousNoBytecode = [Environment]::GetEnvironmentVariable('PYTHONDONTWRITEBYTECODE','Process')
$env:PYTHONDONTWRITEBYTECODE = '1'
try {
    $scripts = Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -Recurse |
        Where-Object { $_.FullName -notmatch '\\node_modules\\' }
    foreach ($file in $scripts) {
        $tokens = $null; $errors = $null
        $null = [Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
        if ($errors.Count) { throw ($errors | ForEach-Object { "$($file.Name):$($_.Extent.StartLineNumber): $($_.Message)" } | Out-String) }
    }
    Write-Host "PowerShell Parser: $($scripts.Count) files passed."
    & (Join-Path $PSScriptRoot 'tests\guards.tests.ps1')
    & (Join-Path $PSScriptRoot 'tests\lifecycle-regressions.tests.ps1')
    foreach ($name in @('host','gate1','auth','gateway')) {
        $compiled = (& $Bicep build (Join-Path $PSScriptRoot "bicep\$name.bicep") --stdout) -join "`n"
        if ($LASTEXITCODE -ne 0) { throw "Offline Bicep compilation failed: $name." }
        Write-Host "Bicep compile: $name passed."
        if ($name -eq 'gateway') {
            & (Join-Path $PSScriptRoot 'tests\gateway.tests.ps1') -Template ($compiled | ConvertFrom-Json -AsHashtable)
        }
    }
    & $Python -B -m unittest discover -s (Join-Path $PSScriptRoot 'tests') -p 'test_*.py' -v
    if ($LASTEXITCODE -ne 0) { throw 'Offline Python tests failed.' }
    & $Node --test (Join-Path $PSScriptRoot 'tests\ui.test.mjs')
    if ($LASTEXITCODE -ne 0) { throw 'Offline Node tests failed.' }
    & $Node --check (Join-Path $PSScriptRoot 'ui\proof.js')
    if ($LASTEXITCODE -ne 0) { throw 'UI syntax check failed.' }
    Write-Host 'OFFLINE authoring checks passed. No cloud queries, deployment, remote build, live ingress or cookie verification.'
} finally {
    [Environment]::SetEnvironmentVariable('PYTHONDONTWRITEBYTECODE',$previousNoBytecode,'Process')
}
