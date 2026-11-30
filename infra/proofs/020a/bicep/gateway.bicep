targetScope = 'resourceGroup'
param slug string
param runId string
param appHost string

var tags = { proof: '020a', proofRun: runId }
resource swa 'Microsoft.Web/staticSites@2023-12-01' = {
  name: 'p020a-${slug}-swa'
  location: 'eastus2'
  tags: tags
  sku: { name: 'Standard', tier: 'Standard' }
  properties: { provider: 'Custom', allowConfigFileUpdates: true }
}
resource profile 'Microsoft.Cdn/profiles@2024-09-01' = {
  name: 'p020a-${slug}-fd'
  location: 'global'
  tags: tags
  sku: { name: 'Standard_AzureFrontDoor' }
  properties: { originResponseTimeoutSeconds: 120 }
}
resource endpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-09-01' = {
  parent: profile
  name: 'p020a-${slug}'
  location: 'global'
  properties: { enabledState: 'Enabled' }
}
// Single origin per group, deliberately no healthProbeSettings. AFD disables
// probes when absent; a protected 401 cannot be treated as an unhealthy origin.
resource functionsGroup 'Microsoft.Cdn/profiles/originGroups@2024-09-01' = {
  parent: profile
  name: 'functions'
  properties: {
    loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3, additionalLatencyInMilliseconds: 0 }
    sessionAffinityState: 'Disabled'
  }
}
resource staticGroup 'Microsoft.Cdn/profiles/originGroups@2024-09-01' = {
  parent: profile
  name: 'static'
  properties: {
    loadBalancingSettings: { sampleSize: 4, successfulSamplesRequired: 3, additionalLatencyInMilliseconds: 0 }
    sessionAffinityState: 'Disabled'
  }
}
resource functionsOrigin 'Microsoft.Cdn/profiles/originGroups/origins@2024-09-01' = {
  parent: functionsGroup
  name: 'functions'
  properties: {
    hostName: appHost
    originHostHeader: appHost
    httpsPort: 443
    httpPort: 80
    priority: 1
    weight: 1000
    enabledState: 'Enabled'
    enforceCertificateNameCheck: true
  }
}
resource staticOrigin 'Microsoft.Cdn/profiles/originGroups/origins@2024-09-01' = {
  parent: staticGroup
  name: 'static'
  properties: {
    hostName: swa.properties.defaultHostname
    originHostHeader: swa.properties.defaultHostname
    httpsPort: 443
    httpPort: 80
    priority: 1
    weight: 1000
    enabledState: 'Enabled'
    enforceCertificateNameCheck: true
  }
}
resource rules 'Microsoft.Cdn/profiles/ruleSets@2024-09-01' = {
  parent: profile
  name: 'proof'
}
resource refreshDeny 'Microsoft.Cdn/profiles/ruleSets/rules@2024-09-01' = {
  parent: rules
  name: 'denyrefresh'
  properties: {
    order: 1
    matchProcessingBehavior: 'Stop'
    conditions: [
      {
        name: 'UrlPath'
        parameters: {
          typeName: 'DeliveryRuleUrlPathMatchConditionParameters'
          operator: 'Equal'
          matchValues: ['/.auth/refresh', '/.auth/refresh/']
          transforms: ['UrlDecode', 'Lowercase']
          negateCondition: false
        }
      }
    ]
    actions: [
      {
        name: 'UrlRewrite'
        parameters: {
          typeName: 'DeliveryRuleUrlRewriteActionParameters'
          sourcePattern: '/'
          destination: '/api/proof/refresh-denied'
          preserveUnmatchedPath: false
        }
      }
      {
        name: 'RouteConfigurationOverride'
        parameters: {
          typeName: 'DeliveryRuleRouteConfigurationOverrideActionParameters'
          originGroupOverride: { originGroup: { id: functionsGroup.id }, forwardingProtocol: 'HttpsOnly' }
          cacheConfiguration: null
        }
      }
      {
        name: 'ModifyResponseHeader'
        parameters: {
          typeName: 'DeliveryRuleHeaderActionParameters'
          headerAction: 'Overwrite'
          headerName: 'Cache-Control'
          value: 'no-store'
        }
      }
    ]
  }
  // Origin overrides require an enabled origin, not just its group.
  dependsOn: [functionsOrigin]
}
resource privateOrigin 'Microsoft.Cdn/profiles/ruleSets/rules@2024-09-01' = {
  parent: rules
  name: 'privateorigin'
  properties: {
    order: 2
    matchProcessingBehavior: 'Continue'
    conditions: [
      {
        name: 'UrlPath'
        parameters: {
          typeName: 'DeliveryRuleUrlPathMatchConditionParameters'
          operator: 'BeginsWith'
          matchValues: ['/api', '/.auth']
          transforms: ['UrlDecode', 'Lowercase']
          negateCondition: false
        }
      }
    ]
    actions: [
      {
        name: 'RouteConfigurationOverride'
        parameters: {
          typeName: 'DeliveryRuleRouteConfigurationOverrideActionParameters'
          originGroupOverride: { originGroup: { id: functionsGroup.id }, forwardingProtocol: 'HttpsOnly' }
          cacheConfiguration: null
        }
      }
    ]
  }
  dependsOn: [functionsOrigin]
}
resource privateHeaders 'Microsoft.Cdn/profiles/ruleSets/rules@2024-09-01' = {
  parent: rules
  name: 'privatenocache'
  properties: {
    order: 3
    matchProcessingBehavior: 'Continue'
    conditions: []
    actions: [
      {
        name: 'ModifyResponseHeader'
        parameters: {
          typeName: 'DeliveryRuleHeaderActionParameters'
          headerAction: 'Overwrite'
          headerName: 'Cache-Control'
          value: 'no-store'
        }
      }
    ]
  }
}
resource pages 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-09-01' = {
  parent: endpoint
  name: 'pages'
  properties: {
    originGroup: { id: staticGroup.id }
    patternsToMatch: ['/*']
    supportedProtocols: ['Https']
    forwardingProtocol: 'HttpsOnly'
    httpsRedirect: 'Enabled'
    linkToDefaultDomain: 'Enabled'
    enabledState: 'Enabled'
    ruleSets: [{ id: rules.id }]
  }
  dependsOn: [staticOrigin, functionsOrigin, refreshDeny, privateOrigin, privateHeaders]
}
output gatewayHost string = endpoint.properties.hostName
output frontDoorId string = profile.properties.frontDoorId
output swaHost string = swa.properties.defaultHostname
output swaId string = swa.id
output profileId string = profile.id
output ownedIds array = [swa.id, profile.id]
