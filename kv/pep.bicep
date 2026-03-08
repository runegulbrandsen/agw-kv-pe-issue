param location string

param keyvaultId string

param privateEndpointSubnetId string

param allowedIpRanges string[]?

var keyvaultName = last(split(keyvaultId, '/'))

var privateEndpointName = 'pep-${keyvaultName}'

var nicName = 'nic-${privateEndpointName}'

module privateDNSZone '../shared/private-dns-zone.bicep' = {
  name: 'DeployVaultCorePrivateDNSZone'
  params: {
    dnsZoneName: 'privatelink.vaultcore.azure.net'
    linkedVnetId: first(split(privateEndpointSubnetId, '/subnets/'))
  }
}

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2025-05-01' = {
  name: privateEndpointName
  location: location
  properties: {
    customNetworkInterfaceName: nicName
    privateLinkServiceConnections: [
      {
        name: 'plsc-${privateEndpointName}'
        properties: {
          privateLinkServiceId: keyvaultId
          groupIds: ['vault']
        }
      }
    ]
    subnet: {
      id: privateEndpointSubnetId
    }
  }

  resource dnsZoneGroups 'privateDnsZoneGroups' = {
    name: 'default'
    properties: {
      privateDnsZoneConfigs: [
        {
          name: 'privatelink-vaultcore-azure-net'
          properties: {
            privateDnsZoneId: privateDNSZone.outputs.privateDnsZoneId
          }
        }
      ]
    }
  }
}

var subnetIdParts = split(privateEndpointSubnetId, '/')

resource privateEndpointSubnet 'Microsoft.Network/virtualNetworks/subnets@2025-05-01' existing = {
  name: '${subnetIdParts[8]}/${subnetIdParts[10]}'
}

module allowKeyVaultAccess 'allow-keyvault-access.bicep' = if(allowedIpRanges != null) {
  name: 'DeployAllowKeyVaultAccess'
  params: {
    nsgName: last(split(privateEndpointSubnet.properties.networkSecurityGroup.id, '/'))
    nicName: nicName
    allowedIpRanges: allowedIpRanges!
  }
  dependsOn: [
    privateEndpoint
  ]
}
