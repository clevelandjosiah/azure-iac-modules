metadata name = 'Platform key vault'
metadata description = 'Key Vault with RBAC authorization, purge protection, network deny by default, and diagnostics to Log Analytics.'
metadata owner = 'platform-engineering'

import { requiredTagsType, diagnosticSettingType } from '../_shared/types.bicep'

@description('Required. Key Vault name. 3 to 24 characters, globally unique.')
@minLength(3)
@maxLength(24)
param name string

@description('Optional. Location for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Optional. SKU name.')
param skuName 'standard' | 'premium' = 'standard'

@description('Optional. Days a deleted vault stays recoverable. Purge protection is always enabled.')
@minValue(7)
@maxValue(90)
param softDeleteRetentionInDays int = 90

@description('Optional. Public network access. Keep Disabled unless a reviewed exception exists.')
param publicNetworkAccess 'Disabled' | 'Enabled' = 'Disabled'

@description('Required. Tags applied to every resource.')
param tags requiredTagsType

@description('Required. Destination for resource logs and metrics.')
param diagnosticSettings diagnosticSettingType

resource vault 'Microsoft.KeyVault/vaults@2024-11-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    tenantId: tenant().tenantId
    sku: {
      family: 'A'
      name: skuName
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: softDeleteRetentionInDays
    enablePurgeProtection: true
    enabledForDeployment: false
    enabledForDiskEncryption: false
    enabledForTemplateDeployment: false
    publicNetworkAccess: publicNetworkAccess
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'
      ipRules: []
      virtualNetworkRules: []
    }
  }
}

resource vaultDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: diagnosticSettings.?name ?? 'diag-to-law'
  scope: vault
  properties: {
    workspaceId: diagnosticSettings.workspaceResourceId
    logs: [
      { categoryGroup: 'allLogs', enabled: true }
    ]
    metrics: [
      { category: 'AllMetrics', enabled: true }
    ]
  }
}

@description('Resource ID of the key vault.')
output resourceId string = vault.id

@description('Name of the key vault.')
output name string = vault.name

@description('Data-plane URI of the key vault.')
output uri string = vault.properties.vaultUri
