targetScope = 'subscription'
param resourceGroupName string
param slug string
param runId string
param tenantId string
param approvedUserIds array
param operatorIpv4 string

resource group 'Microsoft.Resources/resourceGroups@2022-09-01' = {
  name: resourceGroupName
  location: 'eastus'
  tags: { proof: '020a', proofRun: runId }
}
module hosting 'host.bicep' = {
  name: '020a-host'
  scope: group
  params: {
    slug: slug
    runId: runId
    tenantId: tenantId
    approvedUserIds: approvedUserIds
    operatorIpv4: operatorIpv4
  }
}
output proofOutputs object = hosting.outputs
