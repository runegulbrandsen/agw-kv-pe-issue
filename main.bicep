targetScope = 'subscription'

param location string = deployment().location

param workload string

param addressPrefix string = '172.16.0.0/20'

resource resourceGroup 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: 'rg-${workload}'
  location: location
}

module log './log/main.bicep' = {
  name: 'DeployLog'
  scope: resourceGroup
  params: {
    location: location
    workload: workload
  }
}

module vnet './vnet/main.bicep' = {
  name: 'DeployVnet'
  scope: resourceGroup
  params: {
    location: location
    workload: workload
    addressPrefix: addressPrefix
  }
}

module kv './kv/main.bicep' = {
  name: 'DeployKv'
  scope: resourceGroup
  params: {
    location: location
    workload: workload
    logId: log.outputs.id
    privateendpointSubnetId: first(map(
      filter(vnet.outputs.subnets, sn => sn.name == 'snet-private-endpoints'),
      sn => sn.id
    ))!
    allowedIpRanges: flatten(map(
      filter(vnet.outputs.subnets, sn => sn.name == 'snet-agw-gateway'),
      sn => sn.addressPrefixes
    ))
  }
}

module agw './agw/main.bicep' = {
  name: 'DeployAgw'
  scope: resourceGroup
  params: {
    location: location
    workload: workload
    capacity: {
      minCount: 0
      maxCount: 2
    }
    availabilityZones: ['1', '2', '3']
    gatewaySubnetId: first(map(filter(vnet.outputs.subnets, sn => sn.name == 'snet-agw-gateway'), sn => sn.id))!
    keyVaultId: kv.outputs.id
    logId: log.outputs.id
    frontendPrivateIPAddress: parseCidr(first(map(
      filter(vnet.outputs.subnets, sn => sn.name == 'snet-agw-gateway'),
      sn => sn.addressPrefixes
    ))![0]).lastUsable
    sslCertificates: [
      'my-ssl-certificate'
    ]
  }
}
