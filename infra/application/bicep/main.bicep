targetScope = 'subscription'
param config object
param configured bool = false

resource group 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: config.resourceGroup
  location: config.location
  tags: { application: 'ai-collage', environment: 'prod' }
}
module application 'application.bicep' = {
  name: 'collage-application'
  scope: group
  params: { config: config, configured: configured }
}
module inference 'inference.bicep' = {
  name: 'collage-inference-permission'
  scope: resourceGroup(split(config.foundryResourceId, '/')[2], split(config.foundryResourceId, '/')[4])
  params: {
    accountName: last(split(config.foundryResourceId, '/'))
    principalId: application.outputs.workloadPrincipalId
  }
}
output appId string = application.outputs.appId
output appHost string = application.outputs.appHost
output swaId string = application.outputs.swaId
output swaHost string = application.outputs.swaHost
output profileId string = application.outputs.profileId
output gatewayHost string = application.outputs.gatewayHost
output frontDoorId string = application.outputs.frontDoorId
output authIdentityId string = application.outputs.authIdentityId
output authPrincipalId string = application.outputs.authPrincipalId
output workloadIdentityId string = application.outputs.workloadIdentityId
output workloadPrincipalId string = application.outputs.workloadPrincipalId
output dataStorageId string = application.outputs.dataStorageId
output workspaceId string = application.outputs.workspaceId
output insightsId string = application.outputs.insightsId
