targetScope = 'resourceGroup'
param config object
param uiOrigin string

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' existing = {
  name: config.dataStorageName
}
resource workload 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' existing = {
  name: '${config.namePrefix}-workload'
}
resource blobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
  properties: {
    deleteRetentionPolicy: { enabled: false, allowPermanentDelete: false }
    cors: {
      corsRules: [
        {
          allowedOrigins: [uiOrigin]
          allowedMethods: ['GET', 'HEAD']
          allowedHeaders: []
          exposedHeaders: ['Content-Type', 'Content-Length', 'x-ms-request-id']
          maxAgeInSeconds: 600
        }
      ]
    }
  }
}
resource delegator 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(storage.id, workload.id, 'image-delegation')
  scope: storage
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'db58b8e5-c6ad-4a2a-8342-4190687cbf4a')
    principalId: workload.properties.principalId
    principalType: 'ServicePrincipal'
  }
}
