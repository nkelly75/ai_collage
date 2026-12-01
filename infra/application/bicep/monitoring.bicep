targetScope = 'resourceGroup'
param prefix string
param location string
param hostPrincipalId string
var tags = { application: 'ai-collage', environment: 'prod' }

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: '${prefix}-logs'
  location: location
  tags: tags
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
    features: { disableLocalAuth: true }
    workspaceCapping: { dailyQuotaGb: -1 }
  }
}
resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: '${prefix}-insights'
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: workspace.id
    DisableLocalAuth: true
    DisableIpMasking: false
    RetentionInDays: 30
  }
}
resource publisher 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(insights.id, hostPrincipalId, 'host-telemetry')
  scope: insights
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '3913510d-42f4-4e42-8a64-420c390055eb')
    principalId: hostPrincipalId
    principalType: 'ServicePrincipal'
  }
}
resource profile 'Microsoft.Cdn/profiles@2024-09-01' existing = { name: '${prefix}-fd' }
resource diagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'application-access'
  scope: profile
  properties: {
    workspaceId: workspace.id
    logs: [{ category: 'FrontDoorAccessLog', enabled: true }]
    metrics: []
  }
}
// AzureDiagnostics cannot be created declaratively; retention.ps1 patches
// actual tables after ingestion, including Application Insights table overrides.
output workspaceId string = workspace.id
output insightsId string = insights.id
output connectionString string = insights.properties.ConnectionString
