metadata name = 'Platform virtual network'
metadata description = 'Virtual network with one NSG per subnet, no default outbound access, and diagnostics to Log Analytics.'
metadata owner = 'platform-engineering'

import { requiredTagsType, diagnosticSettingType } from '../_shared/types.bicep'

@description('A subnet to create. Every subnet gets its own network security group.')
type subnetType = {
  @description('Required. Subnet name.')
  name: string

  @description('Required. Subnet address prefix in CIDR notation.')
  addressPrefix: string
}

@description('Required. Name of the virtual network.')
@minLength(2)
@maxLength(64)
param name string

@description('Optional. Location for all resources. Defaults to the resource group location.')
param location string = resourceGroup().location

@description('Required. Address prefixes of the virtual network.')
@minLength(1)
param addressPrefixes string[]

@description('Required. Subnets to create.')
@minLength(1)
param subnets subnetType[]

@description('Required. Tags applied to every resource.')
param tags requiredTagsType

@description('Required. Destination for resource logs and metrics.')
param diagnosticSettings diagnosticSettingType

var diagnosticSettingName = diagnosticSettings.?name ?? 'diag-to-law'

resource nsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = [
  for subnet in subnets: {
    name: 'nsg-${name}-${subnet.name}'
    location: location
    tags: tags
    properties: {
      securityRules: []
    }
  }
]

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: addressPrefixes
    }
    subnets: [
      for (subnet, i) in subnets: {
        name: subnet.name
        properties: {
          addressPrefix: subnet.addressPrefix
          defaultOutboundAccess: false
          privateEndpointNetworkPolicies: 'Enabled'
          networkSecurityGroup: {
            id: nsg[i].id
          }
        }
      }
    ]
  }
}

resource vnetDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: diagnosticSettingName
  scope: vnet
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

resource nsgDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
  for (subnet, i) in subnets: {
    name: diagnosticSettingName
    scope: nsg[i]
    properties: {
      workspaceId: diagnosticSettings.workspaceResourceId
      logs: [
        { categoryGroup: 'allLogs', enabled: true }
      ]
    }
  }
]

@description('Resource ID of the virtual network.')
output resourceId string = vnet.id

@description('Name of the virtual network.')
output name string = vnet.name

@description('Resource IDs of the subnets, in the order given.')
output subnetResourceIds string[] = [
  for subnet in subnets: resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, subnet.name)
]
