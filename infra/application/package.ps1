#requires -Version 7.0
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot ('.artifacts\functions-' + [guid]::NewGuid().ToString('N')))
)
. (Join-Path $PSScriptRoot 'Common.ps1')
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
$output = [IO.Path]::GetFullPath($OutputDirectory)
if (Test-Path -LiteralPath $output) { throw 'Package output must be a new directory; existing data is never removed.' }
if ($output.StartsWith((Join-Path $root 'ai_collage'), [StringComparison]::OrdinalIgnoreCase) -or
    $output.StartsWith((Join-Path $root 'api'), [StringComparison]::OrdinalIgnoreCase)) { throw 'Do not stage inside source packages.' }
$null = New-Item -ItemType Directory -Path $output

$requirements = [Collections.Generic.List[string]]::new()
$stack = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
function Add-Requirements([string]$Path) {
    $path = [IO.Path]::GetFullPath($Path)
    if (-not $path.StartsWith("$root\", [StringComparison]::OrdinalIgnoreCase) -or -not $stack.Add($path)) {
        throw 'Requirements include escapes the repository or forms a cycle.'
    }
    foreach ($raw in Get-Content -LiteralPath $path) {
        $line = $raw.Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        if ($line -match '^-r\s+(.+)$') { Add-Requirements (Join-Path (Split-Path $path -Parent) $Matches[1]); continue }
        if ($line.StartsWith('-') -or $line -match '://|@|\\') { throw "Unsupported production requirement: $line." }
        if (-not $requirements.Contains($line)) { $requirements.Add($line) }
    }
    $null = $stack.Remove($path)
}
Add-Requirements (Join-Path $root 'api\requirements.txt')
[IO.File]::WriteAllLines((Join-Path $output 'requirements.txt'), $requirements)

foreach ($name in @('function_app.py','access.py','storage_config.py','request_metrics.py','blob_metrics.py','host.json')) {
    Copy-Item -LiteralPath (Join-Path $root "api\$name") -Destination $output
}
foreach ($area in @('','engine','agent','application','storage')) {
    $source = Join-Path $root "ai_collage\$area"
    $destination = Join-Path $output "ai_collage\$area"
    $null = New-Item -ItemType Directory -Path $destination -Force
    Get-ChildItem -LiteralPath $source -Filter '*.py' -File | Copy-Item -Destination $destination
}
foreach ($relative in @('ai_collage\agent\prompts\request-intent.md','ai_collage\agent\prompts\layout-agent.md','docs\layout-format.md')) {
    $destination = Join-Path $output $relative
    $null = New-Item -ItemType Directory -Path (Split-Path $destination -Parent) -Force
    Copy-Item -LiteralPath (Join-Path $root $relative) -Destination $destination
}
[IO.File]::WriteAllText((Join-Path $output '.funcignore'), "__pycache__/`n*.pyc`n")
Write-Host "Staged source and generated production requirements at $output. No dependencies installed or cloud calls."
return $output
