@description('The capacity configuration for the Application Gateway.')
@export()
type Capacity = {
  @description('The capacity (instance count) for the Application Gateway if not autoscaling is used. Required if autoscaling is not used.')
  count: int?
  @description('The minimum capacity (instance count) for the Application Gateway when autoscaling is used.')
  minCount: int?
  @description('The maximum capacity (instance count) for the Application Gateway when autoscaling is used.')
  maxCount: int?
}

@description('WAF configuration parameters.')
@export()
type WafConfiguration = {
  @description('The mode the WAF should operate in.')
  firewallMode: 'Prevention' | 'Detection'
  @description('Indicates whether file upload enforcement is enabled.')
  fileUploadEnforcement: bool?
  @description('The maximum size of file uploads in megabytes.')
  fileUploadLimitInMb: int?
  @description('Indicates whether the WAF should inspect the request body.')
  requestBodyCheck: bool?
  @description('Indicates whether request body enforcement is enabled.')
  requestBodyEnforcement: bool?
  @description('The maximum size of the request body in kilobytes.')
  maxRequestBodySizeInKb: int?
  @description('The maximum size of the request body to inspect in kilobytes.')
  requestBodyInspectLimitInKB: int?
}
