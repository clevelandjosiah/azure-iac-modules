metadata name = 'Platform storage account'
metadata description = 'StorageV2 account with TLS 1.2, shared key disabled, public access disabled, soft delete, and diagnostics to Log Analytics.'
metadata owner = 'platform-engineering'

import { requiredTagsType, diagnosticSettingType } from '../_shared/types.bicep'

@description('Required. Storage account name. 3 to 24 lowercase letters and numbers, globally unique.')
@minLength(3)
@maxLength(24)
param name string

@description('Optional. Location for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Optional. Replication SKU. Geo-redundant by default.')
param skuName 'Standard_LRS' | 'Standard_ZRS' | 'Standard_GRS' | 'Standard_GZRS' | 'Standard_RAGRS' | 'Standard_RAGZRS' = 'Standard_GRS'

@description('Optional. Public network access. Keep Disabled unless a reviewed exception exists.')
param publicNetworkAccess 'Disabled' | 'Enabled' = 'Disabled'

@description('Optional. Soft delete retention for blobs and containers, in days.')
@minValue(1)
@maxValue(365)
param softDeleteRetentionInDays int = 7

@description('Required. Tags applied to every resource.')
param tags requiredTagsType

@description('Required. Destination for resource logs and metrics.')
param diagnosticSettings diagnosticSettingType

var diagnosticSettingName = diagnosticSettings.?name ?? 'diag-to-law'

resource storage 'Microsoft.Storage/storageAccounts@2024-01-01' = {
  name: name
  location: location
  tags: tags
  kind: 'StorageV2'
  sku: {
    name: skuName
  }
  properties: {
    accessTier: 'Hot'
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    allowCrossTenantReplication: false
    defaultToOAuthAuthentication: true
    publicNetworkAccess: publicNetworkAccess
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'
      ipRules: []
      virtualNetworkRules: []
    }
    encryption: {
      keySource: 'Microsoft.Storage'
      requireInfrastructureEncryption: true
      services: {
        blob: { enabled: true, keyType: 'Account' }
        file: { enabled: true, keyType: 'Account' }
      }
    }
  }
}

resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2024-01-01' = {
  parent: storage
  name: 'default'
  properties: {
    deleteRetentionPolicy: {
      enabled: true
      days: softDeleteRetentionInDays
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: softDeleteRetentionInDays
    }
  }
}

resource storageDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: diagnosticSettingName
  scope: storage
  properties: {
    workspaceId: diagnosticSettings.workspaceResourceId
    metrics: [
      { category: 'Transaction', enabled: true }
    ]
  }
}

resource blobDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: diagnosticSettingName
  scope: blobService
  properties: {
    workspaceId: diagnosticSettings.workspaceResourceId
    logs: [
      { categoryGroup: 'allLogs', enabled: true }
    ]
    metrics: [
      { category: 'Transaction', enabled: true }
    ]
  }
}

@description('Resource ID of the storage account.')
output resourceId string = storage.id

@description('Name of the storage account.')
output name string = storage.name
