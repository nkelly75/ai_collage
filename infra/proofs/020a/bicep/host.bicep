targetScope = 'resourceGroup'

param slug string
param runId string
param tenantId string
param approvedUserIds array
param operatorIpv4 string

var suffix = uniqueString(subscription().id, resourceGroup().id, slug)
var tags = { proof: '020a', proofRun: runId }
var storageName = 'p020a${suffix}'

resource hostIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: 'p020a-${slug}-host'
  location: 'eastus'
  tags: tags
}
resource authIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: 'p020a-${slug}-auth'
  location: 'eastus'
  tags: tags
}
resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageName
  location: 'eastus'
  tags: tags
  kind: 'StorageV2'
  sku: { name: 'Standard_LRS' }
  properties: {
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    publicNetworkAccess: 'Enabled'
    networkAcls: { defaultAction: 'Allow', bypass: 'None' }
  }
}
resource blobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
}
resource packages 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobs
  name: 'deployment'
  properties: { publicAccess: 'None' }
}
// HTTP-only host: Blob Data Owner supplies host containers/keys; queue/table roles
// are unnecessary without queues, Durable Functions or diagnostic table writes.
resource hostBlobRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(storage.id, hostIdentity.id, 'host-blob-owner')
  scope: storage
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b7e6dc6d-f1e8-4753-8033-0f276bb0955b')
    principalId: hostIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}
resource plan 'Microsoft.Web/serverfarms@2024-04-01' = {
  name: 'p020a-${slug}-plan'
  location: 'eastus'
  tags: tags
  kind: 'functionapp'
  sku: { name: 'FC1', tier: 'FlexConsumption' }
  properties: { reserved: true }
}
resource app 'Microsoft.Web/sites@2024-04-01' = {
  name: 'p020a-${slug}-func'
  location: 'eastus'
  tags: tags
  kind: 'functionapp,linux'
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${hostIdentity.id}': {}
      '${authIdentity.id}': {}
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
      ipSecurityRestrictions: [
        { name: 'operator', ipAddress: operatorIpv4, action: 'Allow', priority: 100 }
      ]
      scmIpSecurityRestrictionsUseMain: false
      scmIpSecurityRestrictionsDefaultAction: 'Deny'
      scmIpSecurityRestrictions: [
        { name: 'operator-publish', ipAddress: operatorIpv4, action: 'Allow', priority: 100 }
      ]
    }
    functionAppConfig: {
      deployment: {
        storage: {
          type: 'blobContainer'
          value: '${storage.properties.primaryEndpoints.blob}deployment'
          authentication: {
            type: 'UserAssignedIdentity'
            userAssignedIdentityResourceId: hostIdentity.id
          }
        }
      }
      runtime: { name: 'python', version: '3.12' }
      scaleAndConcurrency: {
        maximumInstanceCount: 1
        instanceMemoryMB: 512
        alwaysReady: []
        triggers: { http: { perInstanceConcurrency: 1 } }
      }
    }
  }
  dependsOn: [hostBlobRole]
}
resource settings 'Microsoft.Web/sites/config@2022-03-01' = {
  parent: app
  name: 'appsettings'
  properties: {
    AzureWebJobsStorage__accountName: storage.name
    AzureWebJobsStorage__credential: 'managedidentity'
    AzureWebJobsStorage__clientId: hostIdentity.properties.clientId
    PROOF_TENANT_ID: tenantId
    PROOF_APPROVED_IDS: join(approvedUserIds, ',')
    PROOF_ORIGIN: 'https://${app.properties.defaultHostName}'
  }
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
output appId string = app.id
output appHost string = app.properties.defaultHostName
output storageId string = storage.id
output storageName string = storage.name
output hostIdentityId string = hostIdentity.id
output hostClientId string = hostIdentity.properties.clientId
output authIdentityId string = authIdentity.id
output authClientId string = authIdentity.properties.clientId
output authPrincipalId string = authIdentity.properties.principalId
output ownedIds array = [hostIdentity.id, authIdentity.id, storage.id, plan.id, app.id]
