# Introduction

This example demonstrates the issue to proves that Application Gateway cannot retrieve a certificate from a Key Vault using the private endpoint on the Key Vault.

The [documentation](https://learn.microsoft.com/en-us/azure/application-gateway/key-vault-certs#verify-firewall-permissions-to-key-vault)https://learn.microsoft.com/en-us/azure/application-gateway/key-vault-certs#verify-firewall-permissions-to-key-vault) statest that this should be possible:

> Steps 1-3 are not required if your Key Vault has a Private Endpoint enabled. The application gateway can access the Key Vault using the private IP address.

But you need to have the key vault Private DNS Zone connected to the Virtual Network where the Application Gateway exists:

> If using Private Endpoints to access Key Vault, you must link the privatelink.vaultcore.azure.net private DNS zone, containing the corresponding record to the referenced Key Vault, to the virtual network containing Application Gateway. Custom DNS servers may continue to be used on the virtual network instead of the Azure DNS provided resolvers, however the private DNS zone needs to remain linked to the virtual network as well.

But, this doesn't work, and you can see this in the `AZKVAuditLogs` table that a `SecretGet` against the certificate in the Key Vault will give a `ResultDescription` of `Connection is not an approved private link and caller was ignored because bypass is not set to 'AzureServices' and PublicNetworkAccess is set to 'Disabled'.` and the `CalleripAddress` is an Azure infrastructure public ip, which states that the only way to do this is to bypass Azure Services.

The documentation actually indirectly confirms this since the steps it refers to is actually 4, not 3 and the last step IS `Select Yes to allow trusted services to bypass the Key Vault's firewall.` and thereby acutally bypassing any of the information boxes in the documenation stating that the private endpoitn solution works.

## How to deploy

```sh
az deployment sub create -n agw-kv-issue -l swedencentral -f main.bicep -p workload=agw-kv-issue
```