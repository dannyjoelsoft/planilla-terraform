# Subred /23 delegada al Container Apps Environment del entorno (Workload Profiles - Consumption).
resource "azurerm_subnet" "snet_cae" {
  name                 = "snet-cae-${var.project_name}-${var.environment}"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = data.azurerm_virtual_network.vnet_shared.name
  address_prefixes     = [var.cae_subnet_address_prefix]

  delegation {
    name = "cae-delegation"

    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

# ----------------------------------------------------------------- Private Endpoint: Key Vault del entorno
resource "azurerm_private_endpoint" "pe_kv" {
  name                = "pe-kv-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  subnet_id           = data.azurerm_subnet.snet_pe_shared.id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-kv-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_key_vault.kv_01.id
    is_manual_connection           = false
    subresource_names              = ["Vault"]
  }

  private_dns_zone_group {
    name                 = "kv-dns-zone-group"
    private_dns_zone_ids = [data.azurerm_private_dns_zone.dns_kv_shared.id]
  }
}
