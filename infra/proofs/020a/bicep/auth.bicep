targetScope = 'resourceGroup'
param appName string
param tenantId string
param clientId string
param approvedUserIds array
param externalHost string
param gateway bool = false

resource app 'Microsoft.Web/sites@2024-04-01' existing = { name: appName }
// This child-only deployment never PUTs the app/runtime/deployment configuration.
resource auth 'Microsoft.Web/sites/config@2022-03-01' = {
  parent: app
  name: 'authsettingsV2'
  properties: {
    platform: { enabled: true, runtimeVersion: '~1' }
    globalValidation: {
      requireAuthentication: true
      unauthenticatedClientAction: 'Return401'
      redirectToProvider: 'azureActiveDirectory'
      excludedPaths: []
    }
    identityProviders: {
      azureActiveDirectory: {
        enabled: true
        registration: {
          clientId: clientId
          clientSecretSettingName: 'OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID'
          openIdIssuer: '${environment().authentication.loginEndpoint}${tenantId}/v2.0'
        }
        login: { loginParameters: ['scope=openid profile email'] }
        validation: {
          allowedAudiences: [clientId]
          defaultAuthorizationPolicy: {
            allowedPrincipals: { identities: approvedUserIds }
          }
        }
      }
    }
    login: {
      allowedExternalRedirectUrls: ['https://${externalHost}/']
      cookieExpiration: { convention: 'FixedTime', timeToExpiration: '00:05:00' }
      tokenStore: { enabled: false, tokenRefreshExtensionHours: 0 }
      nonce: { validateNonce: true, nonceExpirationInterval: '00:05:00' }
    }
    httpSettings: {
      requireHttps: true
      forwardProxy: { convention: gateway ? 'Standard' : 'NoProxy' }
    }
  }
}
