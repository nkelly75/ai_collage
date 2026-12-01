targetScope = 'resourceGroup'
param prefix string
param staticLocation string
param appHost string
var tags = { application: 'ai-collage', environment: 'prod' }
resource swa 'Microsoft.Web/staticSites@2023-12-01' = {
  name: '${prefix}-ui'
  location: staticLocation
  tags: tags
  sku: { name: 'Standard', tier: 'Standard' }
  properties: { provider: 'Custom', allowConfigFileUpdates: true }
}
resource profile 'Microsoft.Cdn/profiles@2024-09-01' = {
  name: '${prefix}-fd'
  location: 'global'
  tags: tags
  sku: { name: 'Standard_AzureFrontDoor' }
  properties: {
    originResponseTimeoutSeconds: 240
    logScrubbing: {
      state: 'Enabled'
      scrubbingRules: [
        { matchVariable: 'RequestIPAddress', selectorMatchOperator: 'EqualsAny', state: 'Enabled' }
        { matchVariable: 'RequestUri', selectorMatchOperator: 'EqualsAny', state: 'Enabled' }
      ]
    }
  }
}
resource endpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-09-01' = {
  parent: profile
  name: prefix
  location: 'global'
  properties: { enabledState: 'Enabled' }
}
// Single origins, no health probes: protected 401s are not unhealthy origins.
resource apiGroup 'Microsoft.Cdn/profiles/originGroups@2024-09-01' = {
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
resource apiOrigin 'Microsoft.Cdn/profiles/originGroups/origins@2024-09-01' = {
  parent: apiGroup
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
  name: 'application'
}
resource refresh 'Microsoft.Cdn/profiles/ruleSets/rules@2024-09-01' = {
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
          destination: '/api/session-refresh-disabled'
          preserveUnmatchedPath: false
        }
      }
      {
        name: 'RouteConfigurationOverride'
        parameters: {
          typeName: 'DeliveryRuleRouteConfigurationOverrideActionParameters'
          originGroupOverride: { originGroup: { id: apiGroup.id }, forwardingProtocol: 'HttpsOnly' }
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
  dependsOn: [apiOrigin]
}
resource privateRoute 'Microsoft.Cdn/profiles/ruleSets/rules@2024-09-01' = {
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
          originGroupOverride: { originGroup: { id: apiGroup.id }, forwardingProtocol: 'HttpsOnly' }
          cacheConfiguration: null
        }
      }
    ]
  }
  dependsOn: [apiOrigin]
}
resource headers 'Microsoft.Cdn/profiles/ruleSets/rules@2024-09-01' = {
  parent: rules
  name: 'nocache'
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
  dependsOn: [staticOrigin, apiOrigin, refresh, privateRoute, headers]
}
output gatewayHost string = endpoint.properties.hostName
output frontDoorId string = profile.properties.frontDoorId
output swaId string = swa.id
output swaHost string = swa.properties.defaultHostname
output profileId string = profile.id
