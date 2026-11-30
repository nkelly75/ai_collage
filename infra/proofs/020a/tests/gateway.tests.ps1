param([Parameter(Mandatory)][hashtable]$Template)
$ErrorActionPreference = 'Stop'
$routes = @($Template.resources | Where-Object { $_.type -eq 'Microsoft.Cdn/profiles/afdEndpoints/routes' })
$rules = @($Template.resources | Where-Object { $_.type -eq 'Microsoft.Cdn/profiles/ruleSets/rules' } |
    Sort-Object { $_.properties.order })
$checks = 0
function Check { param([bool]$Value,[string]$Message); if (-not $Value) { throw $Message }; $script:checks++ }

function Model-Forward {
    param([string]$IncomingPath)
    # Model the documented route-prefix/originPath semantics using the actual
    # compiled template. This is offline, not proof of ingress normalization.
    $matches = @()
    foreach ($route in $routes) {
        foreach ($pattern in $route.properties.patternsToMatch) {
            $prefix = $pattern.TrimEnd('*')
            if (($pattern.EndsWith('*') -and $IncomingPath.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) -or
                $IncomingPath.Equals($pattern,[StringComparison]::OrdinalIgnoreCase)) {
                $matches += @{ route = $route; prefix = $prefix.TrimEnd('/'); specificity = $prefix.Length }
            }
        }
    }
    $selected = $matches | Sort-Object specificity -Descending | Select-Object -First 1
    if (-not $selected) { throw 'No modeled route.' }
    $route = $selected.route.properties
    $prefix = $selected.prefix
    $originPrefix = if ($route.ContainsKey('originPath')) { $route.originPath.TrimEnd('/') } else { $prefix }
    $path = if ($route.ContainsKey('originPath')) { $originPrefix + $IncomingPath.Substring($prefix.Length) } else { $IncomingPath }
    $group = $route.originGroup.id
    $noStore = $false
    $cacheDisabled = -not $route.ContainsKey('cacheConfiguration')
    foreach ($rule in $rules) {
        $matched = $true
        foreach ($condition in $rule.properties.conditions) {
            if ($condition.name -ne 'UrlPath') { throw 'Unsupported modeled condition.' }
            $parameters = $condition.parameters
            $candidate = $IncomingPath
            foreach ($transform in $parameters.transforms) {
                switch ($transform) {
                    UrlDecode { $candidate = [Uri]::UnescapeDataString($candidate) }
                    Lowercase { $candidate = $candidate.ToLowerInvariant() }
                    default { throw 'Unsupported modeled transform.' }
                }
            }
            $one = $false
            foreach ($value in $parameters.matchValues) {
                switch ($parameters.operator) {
                    Equal { if ($candidate -ceq $value) { $one = $true } }
                    BeginsWith { if ($candidate.StartsWith($value,[StringComparison]::Ordinal)) { $one = $true } }
                    default { throw 'Unsupported modeled operator.' }
                }
            }
            if ($parameters.negateCondition) { $one = -not $one }
            $matched = $matched -and $one
        }
        if (-not $matched) { continue }
        foreach ($action in $rule.properties.actions) {
            $parameters = $action.parameters
            switch ($action.name) {
                UrlRewrite {
                    $relative = $IncomingPath.Substring($prefix.Length)
                    if ($relative.StartsWith($parameters.sourcePattern,[StringComparison]::Ordinal)) {
                        $tail = if ($parameters.preserveUnmatchedPath) { $relative.Substring($parameters.sourcePattern.Length) } else { '' }
                        $path = $originPrefix + $parameters.destination + $tail
                    }
                }
                RouteConfigurationOverride {
                    if ($parameters.ContainsKey('originGroupOverride')) { $group = $parameters.originGroupOverride.originGroup.id }
                    $cacheDisabled = $parameters.ContainsKey('cacheConfiguration') -and $null -eq $parameters.cacheConfiguration
                }
                ModifyResponseHeader {
                    if ($parameters.headerName -eq 'Cache-Control' -and $parameters.value -eq 'no-store') { $noStore = $true }
                }
                default { throw 'Unsupported modeled action.' }
            }
        }
        if ($rule.properties.matchProcessingBehavior -eq 'Stop') { break }
    }
    return @{ path = $path; group = $group; noStore = $noStore; cacheDisabled = $cacheDisabled }
}

$functionsId = @($rules[0].properties.actions | Where-Object { $_.name -eq 'RouteConfigurationOverride' })[0].parameters.originGroupOverride.originGroup.id
foreach ($rule in @($rules | Where-Object { @($_.properties.actions | Where-Object { $_.name -eq 'RouteConfigurationOverride' }).Count })) {
    Check (@($rule.dependsOn | Where-Object { $_ -match "originGroups/origins.*'functions'" }).Count -eq 1) 'Origin-override rule must wait for its enabled Functions origin, not just the origin group.'
}
foreach ($path in @('/api/proof/data','/api/proof/image','/api/proof/download','/.auth/login/aad/callback','/.auth/logout')) {
    $result = Model-Forward $path
    Check ($result.path -ceq $path) "Ordinary path stripped/rewritten: $path -> $($result.path)"
    Check ($result.group -ceq $functionsId) "Ordinary API/auth request did not reach Functions: $path"
    Check ($result.noStore -and $result.cacheDisabled) "Private caching is not disabled: $path"
}
foreach ($path in @('/.auth/refresh','/.auth/refresh/','/.AUTH/ReFrEsH','/%2eauth/%72efresh')) {
    $result = Model-Forward $path
    Check ($result.path -ceq '/api/proof/refresh-denied' -and $result.group -ceq $functionsId) "Refresh denial forwarding failed: $path"
    Check ($result.noStore -and $result.cacheDisabled) "Refresh caching is not disabled: $path"
}
Check ($routes.Count -eq 1 -and $routes[0].properties.patternsToMatch.Count -eq 1 -and
    $routes[0].properties.patternsToMatch[0] -eq '/*' -and -not $routes[0].properties.ContainsKey('originPath')) 'Gateway must have one root-context route with no prefix replacement.'
foreach ($path in @('/','/proof.js','/missing.png')) {
    $result = Model-Forward $path
    Check ($result.path -ceq $path -and $result.group -ceq $routes[0].properties.originGroup.id) "Static path did not retain root routing: $path"
}
$near = Model-Forward '/.auth/refresh-more'
Check ($near.path -ceq '/.auth/refresh-more' -and $near.group -ceq $functionsId) 'Refresh denial incorrectly rewrote a non-exact auth path.'
Write-Host "Compiled-template offline forwarding model: $checks passed; no live gateway requests."
