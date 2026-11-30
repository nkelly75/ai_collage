function Assert-DirectoryOwned {
    if (-not $script:State.directory.ContainsKey('applicationId')) { throw 'No owned proof registration recorded.' }
    $app = Invoke-Rest GET "https://graph.microsoft.com/v1.0/applications/$($script:State.directory.applicationId)" $null
    if ($app.displayName -cne "p020a-$($script:Target.slug)-auth" -or $app.description -cne "020a:$($script:State.runId)" -or
        $app.appId -ne $script:State.directory.clientId -or $app.signInAudience -ne 'AzureADMyOrg' -or
        $app.passwordCredentials.Count -ne 0 -or $app.keyCredentials.Count -ne 0) {
        throw 'Proof registration ownership/configuration mismatch; no unrelated directory objects may be modified.'
    }
    if ($script:State.directory.ContainsKey('servicePrincipalId') -and -not $script:State.directory.ContainsKey('spDeleted')) {
        $sp = Invoke-Rest GET "https://graph.microsoft.com/v1.0/servicePrincipals/$($script:State.directory.servicePrincipalId)" $null
        if ($sp.appId -ne $app.appId -or $sp.appRoleAssignmentRequired -ne $true) {
            throw 'Proof enterprise application is not assignment-required/owned.'
        }
    }
    if ($script:State.directory.ContainsKey('ficId') -and -not $script:State.directory.ContainsKey('ficDeleted')) {
        $fic = Invoke-Rest GET "https://graph.microsoft.com/v1.0/applications/$($app.id)/federatedIdentityCredentials/$($script:State.directory.ficId)" $null
        if ($fic.name -ne '020a-easyauth' -or $fic.subject -ne $script:State.outputs.authPrincipalId -or
            $fic.issuer -ne "https://login.microsoftonline.com/$($script:Target.tenantId)/v2.0" -or
            $fic.audiences.Count -ne 1 -or $fic.audiences[0] -ne 'api://AzureADTokenExchange') {
            throw 'Federated credential trust differs from the owned Easy Auth identity.'
        }
    }
    return $app
}

function Assert-Users {
    $main = Invoke-Rest GET "https://graph.microsoft.com/v1.0/users/$($script:Target.mainUserId)?`$select=id,userType,accountEnabled" $null
    $guest = Invoke-Rest GET "https://graph.microsoft.com/v1.0/users/$($script:Target.guestUserId)?`$select=id,userType,accountEnabled" $null
    if ($main.id -ne $script:Target.mainUserId -or -not $main.accountEnabled -or
        $guest.id -ne $script:Target.guestUserId -or $guest.userType -ne 'Guest' -or -not $guest.accountEnabled) {
        throw 'Existing enabled main and confirmed enabled non-admin guest objects required.'
    }
    $roles = Invoke-Rest GET "https://graph.microsoft.com/v1.0/users/$($script:Target.guestUserId)/transitiveMemberOf/microsoft.graph.directoryRole?`$select=id" $null
    if ($roles.value.Count -ne 0 -or $roles.ContainsKey('@odata.nextLink')) { throw 'Guest must have no directory administration roles; incomplete results are not accepted.' }
}

function Set-ProofAssignment {
    param([string]$UserId)
    if ($UserId -notin @($script:Target.mainUserId,$script:Target.guestUserId)) { throw 'Only explicit approved user assignments allowed.' }
    $sp = $script:State.directory.servicePrincipalId
    $assignments = Invoke-Rest GET "https://graph.microsoft.com/v1.0/servicePrincipals/$sp/appRoleAssignedTo" $null
    if ($assignments.ContainsKey('@odata.nextLink')) { throw 'Unexpected assignment pagination.' }
    foreach ($assignment in $assignments.value) {
        if ($assignment.principalId -notin @($script:Target.mainUserId,$script:Target.guestUserId)) {
            throw 'Unrelated enterprise app assignment found; stop.'
        }
    }
    $existing = @($assignments.value | Where-Object { $_.principalId -eq $UserId })
    if ($existing.Count) {
        if ($existing.Count -ne 1 -or -not $script:State.directory.assignments.ContainsKey($UserId) -or
            $existing[0].id -ne $script:State.directory.assignments[$UserId]) { throw 'Unmanifested assignment; do not adopt.' }
        return
    }
    $value = Invoke-Rest POST "https://graph.microsoft.com/v1.0/servicePrincipals/$sp/appRoleAssignedTo" @{
        principalId = $UserId; resourceId = $sp; appRoleId = '00000000-0000-0000-0000-000000000000'
    }
    $script:State.directory.assignments[$UserId] = $value.id
    Save-State
}

function Initialize-Directory {
    Assert-Users
    $name = "p020a-$($script:Target.slug)-auth"
    if (-not $script:State.directory.ContainsKey('applicationId')) {
        $found = Invoke-Rest GET "https://graph.microsoft.com/v1.0/applications?`$filter=displayName%20eq%20'$name'" $null
        if ($found.value.Count -ne 0 -or $found.ContainsKey('@odata.nextLink')) { throw 'Existing directory name cannot be adopted.' }
        $app = Invoke-Rest POST 'https://graph.microsoft.com/v1.0/applications' @{
            displayName = $name; description = "020a:$($script:State.runId)"; signInAudience = 'AzureADMyOrg'
            web = @{ redirectUris = @("https://$($script:State.outputs.appHost)/.auth/login/aad/callback")
                implicitGrantSettings = @{ enableAccessTokenIssuance = $false; enableIdTokenIssuance = $false } }
            requiredResourceAccess = @()
        }
        $script:State.directory = @{
            applicationId = $app.id; clientId = $app.appId; assignments = @{}
        }
        Save-State
    }
    $null = Assert-DirectoryOwned
    if (-not $script:State.directory.ContainsKey('servicePrincipalId')) {
        $sp = Invoke-Rest POST 'https://graph.microsoft.com/v1.0/servicePrincipals' @{
            appId = $script:State.directory.clientId; appRoleAssignmentRequired = $true
            tags = @("020a:$($script:State.runId)")
        }
        $script:State.directory.servicePrincipalId = $sp.id
        Save-State
    }
    if (-not $script:State.directory.ContainsKey('ficId')) {
        $fic = Invoke-Rest POST "https://graph.microsoft.com/v1.0/applications/$($script:State.directory.applicationId)/federatedIdentityCredentials" @{
            name = '020a-easyauth'; description = "020a:$($script:State.runId)"
            issuer = "https://login.microsoftonline.com/$($script:Target.tenantId)/v2.0"
            subject = $script:State.outputs.authPrincipalId
            audiences = @('api://AzureADTokenExchange')
        }
        $script:State.directory.ficId = $fic.id
        Save-State
    }
    Set-ProofAssignment $script:Target.mainUserId
    Set-ProofAssignment $script:Target.guestUserId
    $script:State.directory.callback = 'direct'
    Save-State
}

function Remove-GuestAssignment {
    $null = Assert-DirectoryOwned
    $guest = $script:Target.guestUserId
    if (-not $script:State.directory.assignments.ContainsKey($guest)) { throw 'Guest assignment already absent; not a new removal test.' }
    $id = $script:State.directory.assignments[$guest]
    $assignment = Invoke-Rest GET "https://graph.microsoft.com/v1.0/servicePrincipals/$($script:State.directory.servicePrincipalId)/appRoleAssignedTo/$id" $null
    if ($assignment.principalId -ne $guest -or $assignment.resourceId -ne $script:State.directory.servicePrincipalId) { throw 'Assignment ownership mismatch.' }
    $null = Invoke-Rest DELETE "https://graph.microsoft.com/v1.0/servicePrincipals/$($script:State.directory.servicePrincipalId)/appRoleAssignedTo/$id" $null
    $script:State.directory.assignments.Remove($guest)
    $script:State.directory.guestRemovedUtc = [DateTime]::UtcNow.ToString('o')
    Save-State
}

function Get-ProofDirectoryInventory {
    $app = Assert-DirectoryOwned
    $directory = $script:State.directory
    $hasSp = $directory.ContainsKey('servicePrincipalId') -and -not $directory.ContainsKey('spDeleted')
    $hasFic = $directory.ContainsKey('ficId') -and -not $directory.ContainsKey('ficDeleted')
    $expectedAssignments = if ($directory.ContainsKey('assignments')) { $directory.assignments } else { @{} }
    $principals = Invoke-Rest GET "https://graph.microsoft.com/v1.0/servicePrincipals?`$filter=appId%20eq%20'$($app.appId)'" $null
    if ($principals.ContainsKey('@odata.nextLink') -or $principals.value.Count -ne $(if ($hasSp) { 1 } else { 0 })) {
        throw 'Unexpected service-principal inventory; never adopt by name or app ID.'
    }
    $sp = $null
    if ($hasSp) {
        $sp = $principals.value[0]
        if ($sp.id -ne $directory.servicePrincipalId -or $sp.appId -ne $app.appId) { throw 'Service-principal manifest mismatch.' }
    } elseif ($expectedAssignments.Count) { throw 'Assignments recorded without a live manifest-owned service principal.' }
    $assignments = @{ value = @() }
    if ($hasSp) {
        $assignments = Invoke-Rest GET "https://graph.microsoft.com/v1.0/servicePrincipals/$($sp.id)/appRoleAssignedTo" $null
        if ($assignments.ContainsKey('@odata.nextLink') -or $assignments.value.Count -ne $expectedAssignments.Count) { throw 'Unexpected assignment inventory.' }
        foreach ($item in $assignments.value) {
            if (-not $expectedAssignments.ContainsKey($item.principalId) -or
                $expectedAssignments[$item.principalId] -ne $item.id -or $item.resourceId -ne $sp.id) {
                throw 'Unmanifested directory assignment; preserve and stop.'
            }
        }
    }
    $fics = Invoke-Rest GET "https://graph.microsoft.com/v1.0/applications/$($app.id)/federatedIdentityCredentials" $null
    if ($fics.ContainsKey('@odata.nextLink') -or $fics.value.Count -ne $(if ($hasFic) { 1 } else { 0 })) {
        throw 'Unexpected federated credential inventory; preserve and stop.'
    }
    if ($hasFic -and ($fics.value[0].id -ne $directory.ficId -or
        $fics.value[0].subject -ne $script:State.outputs.authPrincipalId)) { throw 'Federated credential manifest mismatch.' }
    return @{ app = $app; sp = $sp; assignments = $assignments.value; fics = $fics.value }
}

function Clear-ProofDirectory {
    if ($script:State.directory.ContainsKey('cleaned')) { throw 'Directory cleanup already recorded; no repeat deletion.' }
    # Verify the complete exact inventory before the first delete, including
    # absence of objects that were never successfully recorded/created.
    $inventory = Get-ProofDirectoryInventory
    foreach ($item in $inventory.assignments) {
        $null = Invoke-Rest DELETE "https://graph.microsoft.com/v1.0/servicePrincipals/$($inventory.sp.id)/appRoleAssignedTo/$($item.id)" $null
        $script:State.directory.assignments.Remove($item.principalId)
        Save-State
    }
    foreach ($fic in $inventory.fics) {
        $null = Invoke-Rest DELETE "https://graph.microsoft.com/v1.0/applications/$($inventory.app.id)/federatedIdentityCredentials/$($fic.id)" $null
        $script:State.directory.ficDeleted = $true
        Save-State
    }
    if ($null -ne $inventory.sp) {
        $null = Invoke-Rest DELETE "https://graph.microsoft.com/v1.0/servicePrincipals/$($inventory.sp.id)" $null
        $script:State.directory.spDeleted = $true
        Save-State
    }
    $null = Invoke-Rest DELETE "https://graph.microsoft.com/v1.0/applications/$($inventory.app.id)" $null
    $script:State.directory.cleaned = $true
    Save-State
    # Existing/invited guest tenant objects are intentionally NEVER deleted.
}
