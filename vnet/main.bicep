param location string

param workload string

param addressPrefix string

resource privateEndpointNsg 'Microsoft.Network/networkSecurityGroups@2025-05-01' = {
  name: 'nsg-${workload}-private-endpoints'
  location: location
  properties: {
    securityRules: [
      {
        name: 'DenyAllInbound'
        properties: {
          description: 'Default rule to deny all inbound traffic.'
          priority: 4096
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2025-05-01' = {
  name: 'vnet-${workload}'
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      {
        name: 'snet-private-endpoints'
        properties: {
          addressPrefix: cidrSubnet(addressPrefix, 24, 0)
          privateEndpointNetworkPolicies: 'NetworkSecurityGroupEnabled'
          networkSecurityGroup: {
            id: privateEndpointNsg.id
          }
        }
      }
      {
        name: 'snet-agw-gateway'
        properties: {
          addressPrefix: cidrSubnet(cidrSubnet(addressPrefix, 24, 1), 28, 1)
        }
      }
    ]
  }
}

output subnets {
  name: string
  id: string
  addressPrefixes: string[]
}[] = map(virtualNetwork.properties.subnets, subnet => {
  name: subnet.name
  id: subnet.id
  addressPrefixes: subnet.properties.addressPrefix != null
    ? [subnet.properties.addressPrefix]
    : subnet.properties.addressPrefixes
})
