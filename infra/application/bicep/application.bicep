targetScope = 'resourceGroup'
param config object
param configured bool
var tags = { application: 'ai-collage', environment: 'prod' }
var approvedUserIds = concat([config.mainUserId], config.guestUserIds)
var blobContributor = subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')

resource hostIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: '${config.namePrefix}-host'
  location: config.location
  tags: tags
}
resource authIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: '${config.namePrefix}-auth'
  location: config.location
  tags: tags
}
resource workloadIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: '${config.namePrefix}-workload'
  location: config.location
  tags: tags
}
resource hostStorage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: config.hostStorageName
  location: config.location
  tags: tags
  kind: 'StorageV2'
  sku: { name: 'Standard_LRS' }
  properties: {
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    defaultToOAuthAuthentication: true
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    publicNetworkAccess: 'Enabled'
  }
}
resource hostBlobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: hostStorage
  name: 'default'
}
resource packages 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: hostBlobs
  name: 'deployment'
  properties: { publicAccess: 'None' }
}
resource hostRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(hostStorage.id, hostIdentity.id, 'host-blob-owner')
  scope: hostStorage
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b7e6dc6d-f1e8-4753-8033-0f276bb0955b')
    principalId: hostIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}
resource dataStorage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: config.dataStorageName
  location: config.location
  tags: tags
  kind: 'StorageV2'
  sku: { name: 'Standard_LRS' }
  properties: {
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    defaultToOAuthAuthentication: true
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    publicNetworkAccess: 'Enabled'
    allowCrossTenantReplication: false
  }
}
resource dataBlobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' existing = {
  parent: dataStorage
  name: 'default'
}
resource data 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: dataBlobs
  name: config.container
  properties: { publicAccess: 'None' }
}
resource dataRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(data.id, workloadIdentity.id, 'project-data')
  scope: data
  properties: {
    roleDefinitionId: blobContributor
    principalId: workloadIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}
resource plan 'Microsoft.Web/serverfarms@2024-04-01' = {
  name: '${config.namePrefix}-plan'
  location: config.location
  tags: tags
  kind: 'functionapp'
  sku: { name: 'FC1', tier: 'FlexConsumption' }
  properties: { reserved: true }
}
resource app 'Microsoft.Web/sites@2024-04-01' = {
  name: '${config.namePrefix}-api'
  location: config.location
  tags: tags
  kind: 'functionapp,linux'
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${hostIdentity.id}': {}
      '${authIdentity.id}': {}
      '${workloadIdentity.id}': {}
    }
  }
  properties: {
    serverFarmId: plan.id
    httpsOnly: true
    publicNetworkAccess: 'Enabled'
    siteConfig: {
      minTlsVersion: '1.2'
      scmMinTlsVersion: '1.2'
      ipSecurityRestrictionsDefaultAction: 'Deny'
      ipSecurityRestrictions: []
      scmIpSecurityRestrictionsUseMain: false
      scmIpSecurityRestrictionsDefaultAction: 'Deny'
      scmIpSecurityRestrictions: [
        { name: 'publisher', ipAddress: config.publisherIpv4Cidr, action: 'Allow', priority: 100 }
      ]
    }
    functionAppConfig: {
      deployment: {
        storage: {
          type: 'blobContainer'
          value: '${hostStorage.properties.primaryEndpoints.blob}deployment'
          authentication: { type: 'UserAssignedIdentity', userAssignedIdentityResourceId: hostIdentity.id }
        }
      }
      runtime: { name: 'python', version: '3.12' }
      scaleAndConcurrency: {
        maximumInstanceCount: 1
        instanceMemoryMB: 2048
        alwaysReady: []
        triggers: { http: { perInstanceConcurrency: 16 } }
      }
    }
  }
  dependsOn: [hostRole, packages]
}
resource scmBasic 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2024-04-01' = {
  parent: app
  name: 'scm'
  properties: { allow: false }
}
resource ftpBasic 'Microsoft.Web/sites/basicPublishingCredentialsPolicies@2024-04-01' = {
  parent: app
  name: 'ftp'
  properties: { allow: false }
}
module gateway 'gateway.bicep' = {
  name: 'collage-gateway'
  params: { prefix: config.namePrefix, staticLocation: config.staticLocation, appHost: app.properties.defaultHostName }
}
module monitoring 'monitoring.bicep' = {
  name: 'collage-monitoring'
  params: {
    prefix: config.namePrefix
    location: config.location
    hostPrincipalId: hostIdentity.properties.principalId
  }
  dependsOn: [gateway]
}
resource settings 'Microsoft.Web/sites/config@2022-03-01' = {
  parent: app
  name: 'appsettings'
  properties: {
    AzureWebJobsStorage__accountName: hostStorage.name
    AzureWebJobsStorage__credential: 'managedidentity'
    AzureWebJobsStorage__clientId: hostIdentity.properties.clientId
    OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID: authIdentity.properties.clientId
    APPLICATIONINSIGHTS_CONNECTION_STRING: monitoring.outputs.connectionString
    APPLICATIONINSIGHTS_AUTHENTICATION_STRING: 'Authorization=AAD;ClientId=${hostIdentity.properties.clientId}'
    AI_COLLAGE_MODE: 'Hosted'
    AI_COLLAGE_API_AUTHORITY: app.properties.defaultHostName
    AI_COLLAGE_UI_ORIGIN: 'https://${gateway.outputs.gatewayHost}'
    AI_COLLAGE_TENANT_ID: config.tenantId
    AI_COLLAGE_APPROVED_IDS: join(approvedUserIds, ',')
    AI_COLLAGE_MANAGED_IDENTITY_CLIENT_ID: workloadIdentity.properties.clientId
    AI_COLLAGE_STORAGE_BACKEND: 'Blob'
    AI_COLLAGE_BLOB_ACCOUNT_URL: 'https://${dataStorage.name}.blob.${environment().suffixes.storage}'
    AI_COLLAGE_BLOB_CONTAINER: config.container
    AI_COLLAGE_BLOB_NAMESPACE: config.namespace
    AI_COLLAGE_DATA_DIR: '/tmp/ai-collage'
    AI_COLLAGE_LIVE: config.liveModelsEnabled ? '1' : '0'
    FUNCTIONS_REQUEST_BODY_SIZE_LIMIT: '167772160'
  }
}
module delivery 'delivery.bicep' = {
  name: 'collage-delivery'
  params: { config: config, uiOrigin: 'https://${gateway.outputs.gatewayHost}' }
  dependsOn: [dataStorage]
}
module auth 'auth.bicep' = {
  name: 'collage-auth'
  params: {
    appName: app.name
    tenantId: config.tenantId
    clientId: configured ? config.directory.clientId : ''
    approvedUserIds: approvedUserIds
    externalHost: gateway.outputs.gatewayHost
    sessionMinutes: config.sessionMinutes
    configured: configured
  }
}
resource web 'Microsoft.Web/sites/config@2024-04-01' = {
  parent: app
  name: 'web'
  properties: {
    minTlsVersion: '1.2'
    scmMinTlsVersion: '1.2'
    ipSecurityRestrictionsDefaultAction: 'Deny'
    ipSecurityRestrictions: configured ? [
      {
        name: 'exact-frontdoor'
        tag: 'ServiceTag'
        ipAddress: 'AzureFrontDoor.Backend'
        action: 'Allow'
        priority: 100
        headers: { 'x-azure-fdid': [gateway.outputs.frontDoorId] }
      }
    ] : []
    scmIpSecurityRestrictionsUseMain: false
    scmIpSecurityRestrictionsDefaultAction: 'Deny'
    scmIpSecurityRestrictions: [
      { name: 'publisher', ipAddress: config.publisherIpv4Cidr, action: 'Allow', priority: 100 }
    ]
  }
  dependsOn: [auth, settings]
}
output appId string = app.id
output appHost string = app.properties.defaultHostName
output swaId string = gateway.outputs.swaId
output swaHost string = gateway.outputs.swaHost
output profileId string = gateway.outputs.profileId
output gatewayHost string = gateway.outputs.gatewayHost
output frontDoorId string = gateway.outputs.frontDoorId
output authIdentityId string = authIdentity.id
output authPrincipalId string = authIdentity.properties.principalId
output workloadIdentityId string = workloadIdentity.id
output workloadPrincipalId string = workloadIdentity.properties.principalId
output dataStorageId string = dataStorage.id
output workspaceId string = monitoring.outputs.workspaceId
output insightsId string = monitoring.outputs.insightsId
