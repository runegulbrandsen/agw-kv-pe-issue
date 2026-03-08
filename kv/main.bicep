param location string

param workload string

param privateendpointSubnetId string

param allowedIpRanges string[]?

param logId string

resource kv 'Microsoft.KeyVault/vaults@2025-05-01' = {
  name: 'kv-${workload}'
  location: location
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      bypass: 'None'
      defaultAction: 'Deny'
    }
    enableRbacAuthorization: true
    enabledForDeployment: false
    enabledForDiskEncryption: false
    enabledForTemplateDeployment: false
    softDeleteRetentionInDays: 90
  }
}

resource kvDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${kv.name}-diagnosticSettings'
  scope: kv
  properties: {
    workspaceId: logId
    logAnalyticsDestinationType: 'Dedicated'
    logs: [
      {
        categoryGroup: 'allLogs'
        enabled: true
      }
      {
        categoryGroup: 'audit'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: false
      }
    ]
  }
}

module pep './pep.bicep' = {
  name: 'DeployKeyVaultPep'
  params: {
    location: location
    keyvaultId: kv.id
    privateEndpointSubnetId: privateendpointSubnetId
    allowedIpRanges: allowedIpRanges
  }
}

@description('The ID of the created Key Vault.')
output id string = kv.id
