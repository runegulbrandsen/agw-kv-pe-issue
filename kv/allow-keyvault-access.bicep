param nsgName string

param nicName string

param allowedIpRanges string[]

resource nic 'Microsoft.Network/networkInterfaces@2025-05-01' existing = {
  name: nicName
}

resource securityRules 'Microsoft.Network/networkSecurityGroups/securityRules@2025-05-01' = {
  name: '${nsgName}/AllowKeyVaultAccess'
  properties: {
    priority: 100
    direction: 'Inbound'
    access: 'Allow'
    protocol: 'Tcp'
    sourceAddressPrefixes: allowedIpRanges
    sourcePortRange: '*'
    destinationAddressPrefixes: map(nic.properties.ipConfigurations, ip => ip.properties.privateIPAddress)
    destinationPortRange: '443'
  }
}
