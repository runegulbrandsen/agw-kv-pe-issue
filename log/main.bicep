param location string

param workload string

resource log 'Microsoft.OperationalInsights/workspaces@2025-07-01' = {
  name: 'log-${workload}'
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30    
  }
}

output id string = log.id
