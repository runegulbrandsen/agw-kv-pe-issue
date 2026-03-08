param dnsZoneName string

param linkedVnetId string

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2024-06-01' = {
  name: dnsZoneName
  location: 'global'

  resource vnetLink 'virtualNetworkLinks' = {
    name: 'link-${last(split(linkedVnetId, '/'))}'
    location: 'global'
    properties: {
      virtualNetwork: {
        id: linkedVnetId
      }
      registrationEnabled: false
    }
  }
}

output privateDnsZoneId string = privateDnsZone.id
