# azure-iac-modules

Platform-owned infrastructure-as-code modules with secure defaults built in.
Bicep modules are published to a private Bicep registry in Azure Container Registry
as OCI artifacts. Every published version is immutable.

## Bicep modules

| Module | Registry path | Secure defaults |
| --- | --- | --- |
| vnet | bicep/modules/vnet | NSG per subnet, no default outbound access, diagnostics on VNet and NSGs |
| keyvault | bicep/modules/keyvault | RBAC authorization, purge protection, public access disabled, network deny |
| storage | bicep/modules/storage | TLS 1.2 minimum, shared key disabled, public access disabled, soft delete |
| loganalytics | bicep/modules/loganalytics | Local auth disabled, daily cap, public ingestion disabled |

Every module requires `tags` of type `requiredTagsType`
(environment, owner, costCenter, dataClassification). Missing tags fail at build time.

## Consuming a module

Add the `br/platform` alias to your bicepconfig.json, then reference a pinned version:

    module vnet 'br/platform:vnet:1.0.0' = {
      name: 'vnet'
      params: { ... }
    }

Never reference a module without a version, and never use a floating tag.

## Releasing a version

1. Merge the change to `main` (the Validate stage must pass).
2. Tag the commit: `git tag -a bicep-<module>-v<major>.<minor>.<patch> -m "<notes>"`.
3. Push the tag. The publish pipeline refuses an existing version, publishes, then locks the tag.

Semantic versioning: patch for fixes with no parameter change, minor for new optional
parameters, major for any breaking change to parameters, outputs or resource names.
