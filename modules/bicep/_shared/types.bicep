metadata name = 'Platform shared types'
metadata description = 'User-defined types shared by every platform module.'

@export()
@description('Tags every platform resource must carry. Additional string tags are allowed.')
type requiredTagsType = {
  @description('Required. Deployment environment.')
  environment: 'dev' | 'test' | 'prod'

  @description('Required. Accountable owner (UPN or team alias).')
  @minLength(3)
  owner: string

  @description('Required. Cost center for chargeback.')
  @minLength(2)
  costCenter: string

  @description('Required. Data classification of the workload.')
  dataClassification: 'public' | 'internal' | 'confidential'

  // Any additional string tag is allowed.
  *: string
}

@export()
@description('Where resource logs and metrics are sent.')
type diagnosticSettingType = {
  @description('Required. Resource ID of the Log Analytics workspace.')
  workspaceResourceId: string

  @description('Optional. Name of the diagnostic setting. Defaults to diag-to-law.')
  name: string?
}
