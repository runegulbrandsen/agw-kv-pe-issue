import { Capacity } from './types.bicep'

param location string

param workload string

param capacity Capacity

param keyVaultId string

param frontendPrivateIPAddress string?

param gatewaySubnetId string

param logId string

param sslCertificates string[]?

@minLength(0)
@maxLength(3)
param availabilityZones string[]?

resource keyVault 'Microsoft.KeyVault/vaults@2021-10-01' existing = {
  name: last(split(keyVaultId, '/'))
}

resource agwManagedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2022-01-31-preview' = {
  name: 'id-${workload}-appgw'
  location: location
}

resource keyVaultSecretUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.name, agwManagedIdentity.name, '4633458b-17de-408a-b874-0445c86b69e6')
  scope: keyVault
  properties: {
    principalType: 'ServicePrincipal'
    principalId: agwManagedIdentity.properties.principalId
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6')
  }
}

resource agwPublicIPAddress 'Microsoft.Network/publicIPAddresses@2025-05-01' = {
  name: 'pip-${workload}-pub-ingress'
  location: location
  sku: {
    name: 'Standard'
    tier: 'Regional'
  }
  zones: availabilityZones
  properties: {
    publicIPAllocationMethod: 'Static'
    dnsSettings: {
      domainNameLabel: '${workload}-pub-ingress'
    }
  }
}

// The AGW resource needs parameters that references itself, so we need to define the resourceId in a variable to avoid circular dependencies.
var agwId = resourceId('Microsoft.Network/applicationGateways', 'agw-${workload}')

var useAvailabilityZones = availabilityZones != null

resource agw 'Microsoft.Network/applicationGateways@2025-05-01' = {
  name: 'agw-${workload}'
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${agwManagedIdentity.id}': {}
    }
  }
  zones: availabilityZones
  properties: {
    sku: {
      name: 'Standard_v2'
      tier: 'Standard_v2'
      family: 'Generation_2'
      capacity: capacity.?count != null
        ? capacity.count! < 2 && useAvailabilityZones == true
          ? 2
          : capacity.count!
        : null
    }
    autoscaleConfiguration: capacity.?minCount != null
      ? {
          minCapacity: capacity.?minCount ?? (useAvailabilityZones == true ? 2 : 0)
          maxCapacity: capacity.?maxCount ?? capacity.?minCount ?? (useAvailabilityZones == true ? 3 : 2)
        }
      : null
    
    gatewayIPConfigurations: [
      {
        name: 'appGatewayIpConfig'
        properties: {
          subnet: {
            id: gatewaySubnetId
          }
        }
      }
    ]

    frontendIPConfigurations: [
      {
        name: 'appGatewayFrontendIP'
        properties: {
          publicIPAddress: {
            id: agwPublicIPAddress.id
          }
        }
      }
      {
        name: 'appGatewayPrivateIP'
        properties: {
          privateIPAllocationMethod: frontendPrivateIPAddress != null ? 'Static' : 'Dynamic'
          privateIPAddress: frontendPrivateIPAddress
          subnet: {
            id: gatewaySubnetId
          }
        }
      }
    ]
    
    frontendPorts: [
      {
        name: 'httpPort'
        properties: {
          port: 80
        }
      }
      {
        name: 'httpsPort'
        properties: {
          port: 443
        }
      }
    ]
    
    sslCertificates: [
      for certificate in sslCertificates ?? []: {
        name: certificate
        properties: {
          keyVaultSecretId: '${keyVault.properties.vaultUri}secrets/${certificate}'
        }
      }
    ]

    // The following settings are dummy settings, should be replaced with actual configuration as needed.
    backendAddressPools: [
      {
        name: 'bepool'
        properties: {
          backendAddresses: []
        }
      }
    ]
    
    httpListeners: [
      {
        name: 'httpListener'
        properties: {
          protocol: 'Http'
          frontendPort: {
            id: '${agwId}/frontendPorts/httpPort'
          }
          frontendIPConfiguration: {
            id: '${agwId}/frontendIPConfigurations/appGatewayFrontendIP'
          }
        }
      }
    ]
    
    backendHttpSettingsCollection: [
      {
        name: 'setting'
        properties: {
          port: 80
          protocol: 'Http'
        }
      }
    ]

    requestRoutingRules: [
      {
        name: 'rule1'
        properties: {
          priority: 1
          httpListener: {
            id: '${agwId}/httpListeners/httpListener'
          }
          backendAddressPool: {
            id: '${agwId}/backendAddressPools/bepool'
          }
          backendHttpSettings: {
            id: '${agwId}/backendHttpSettingsCollection/setting'
          }
        }
      }
    ]
  }
}

resource kvDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${agw.name}-diagnosticSettings'
  scope: agw
  properties: {
    workspaceId: logId
    logAnalyticsDestinationType: 'Dedicated'
    logs: [
      {
        categoryGroup: 'allLogs'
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

output id string = agw.id
