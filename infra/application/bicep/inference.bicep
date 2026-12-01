targetScope = 'resourceGroup'
param accountName string
param principalId string
resource account 'Microsoft.CognitiveServices/accounts@2023-05-01' existing = { name: accountName }
resource inferenceRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(account.id, principalId, 'collage-inference')
  scope: account
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '5e0bd9bd-7b93-4f28-af87-19fc36ad61bd')
    principalId: principalId
    principalType: 'ServicePrincipal'
  }
}
