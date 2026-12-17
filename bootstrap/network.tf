resource "azurerm_virtual_network" "vnet_01" {
  name                = "vnet-${var.project_name}-${var.location}"
  location            = azurerm_resource_group.tfstate.location
  resource_group_name = azurerm_resource_group.tfstate.name
  address_space       = [var.vnet_address_space]
  tags                = local.tags
}

# Subred /24 dedicada a Private Endpoints (SQL Server compartido y Key Vaults por ambiente).
resource "azurerm_subnet" "snet_pe" {
  name                              = "snet-pe-${var.project_name}"
  resource_group_name               = azurerm_resource_group.tfstate.name
  virtual_network_name              = azurerm_virtual_network.vnet_01.name
  address_prefixes                  = [cidrsubnet(var.vnet_address_space, 8, 2)]
  private_endpoint_network_policies = "Disabled"
}

# ----------------------------------------------------------------- Private DNS & Endpoint: SQL
resource "azurerm_private_dns_zone" "dns_sql" {
  name                = "privatelink.database.windows.net"
  resource_group_name = azurerm_resource_group.tfstate.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_sql_link" {
  name                 = "dns-sql-link-${var.project_name}"
  private_dns_zone_id  = azurerm_private_dns_zone.dns_sql.id
  virtual_network_id   = azurerm_virtual_network.vnet_01.id
  registration_enabled = false
  tags                 = local.tags
}

resource "azurerm_private_endpoint" "pe_sql" {
  name                = "pe-sql-${var.project_name}"
  location            = azurerm_resource_group.tfstate.location
  resource_group_name = azurerm_resource_group.tfstate.name
  subnet_id           = azurerm_subnet.snet_pe.id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-sql-${var.project_name}"
    private_connection_resource_id = azurerm_mssql_server.sql_01.id
    is_manual_connection           = false
    subresource_names              = ["sqlServer"]
  }

  private_dns_zone_group {
    name                 = "sql-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.dns_sql.id]
  }
}

# ----------------------------------------------------------------- Private DNS: Key Vault
resource "azurerm_private_dns_zone" "dns_kv" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.tfstate.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_kv_link" {
  name                 = "dnslink-kv-${var.project_name}"
  private_dns_zone_id  = azurerm_private_dns_zone.dns_kv.id
  virtual_network_id   = azurerm_virtual_network.vnet_01.id
  registration_enabled = false
  tags                 = local.tags
}
