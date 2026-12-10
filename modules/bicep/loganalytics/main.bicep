metadata name = 'Platform Log Analytics workspace'
metadata description = 'Log Analytics workspace with local auth disabled, an ingestion cap, public ingestion disabled, and self-audit diagnostics.'
metadata owner = 'platform-engineering'

import { requiredTagsType } from '../_shared/types.bicep'

@description('Required. Workspace name.')
@minLength(4)
@maxLength(63)
param name string

@description('Optional. Location for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Optional. Interactive retention in days.')
@minValue(30)
@maxValue(730)
param retentionInDays int = 30

@description('Optional. Daily ingestion cap in GB. Use -1 for no cap.')
@minValue(-1)
param dailyQuotaGb int = 1

@description('Optional. Public network access for ingestion.')
param publicNetworkAccessForIngestion 'Disabled' | 'Enabled' = 'Disabled'

@description('Optional. Public network access for queries. Enabled so the portal and pipeline can query without a private link scope.')
param publicNetworkAccessForQuery 'Disabled' | 'Enabled' = 'Enabled'

@description('Required. Tags applied to every resource.')
param tags requiredTagsType

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: retentionInDays
    workspaceCapping: {
      dailyQuotaGb: dailyQuotaGb
    }
    publicNetworkAccessForIngestion: publicNetworkAccessForIngestion
    publicNetworkAccessForQuery: publicNetworkAccessForQuery
    features: {
      disableLocalAuth: true
      enableLogAccessUsingOnlyResourcePermissions: true
    }
  }
}

resource workspaceDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'diag-to-self'
  scope: workspace
  properties: {
    workspaceId: workspace.id
    logs: [
      { categoryGroup: 'audit', enabled: true }
    ]
    metrics: [
      { category: 'AllMetrics', enabled: true }
    ]
  }
}

@description('Resource ID of the workspace.')
output resourceId string = workspace.id

@description('Name of the workspace.')
output name string = workspace.name
