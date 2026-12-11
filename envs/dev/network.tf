resource "azurerm_virtual_network" "vnet_01" {
  name                = "vnet-${var.project_name}-${var.location}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  address_space       = [var.vnet_address_space]
  tags                = local.tags
}

# Subred /23 delegada al Container Apps Environment (Workload Profiles - Consumption).
resource "azurerm_subnet" "snet_cae" {
  name                 = "snet-cae-${var.project_name}-${var.environment}"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.vnet_01.name
  address_prefixes     = [cidrsubnet(var.vnet_address_space, 7, 0)]

  delegation {
    name = "cae-delegation"

    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

# Subred /24 dedicada a Private Endpoints (SQL Server y Key Vault).
resource "azurerm_subnet" "snet_pe" {
  name                              = "snet-pe-${var.project_name}-${var.environment}"
  resource_group_name               = data.azurerm_resource_group.main.name
  virtual_network_name              = azurerm_virtual_network.vnet_01.name
  address_prefixes                  = [cidrsubnet(var.vnet_address_space, 8, 2)]
  private_endpoint_network_policies = "Disabled"
}

# ----------------------------------------------------------------- Private DNS & Endpoint: SQL
resource "azurerm_private_dns_zone" "dns_sql" {  
  name                = "dns-sql-${var.project_name}-${var.environment}"
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_sql_link" {
  name                 = "dns-sql-link-${var.project_name}-${var.environment}"
  private_dns_zone_id  = azurerm_private_dns_zone.dns_sql.id
  virtual_network_id   = azurerm_virtual_network.vnet_01.id
  registration_enabled = false
  tags                 = local.tags
}

resource "azurerm_private_endpoint" "pe_sql" {
  name                = "pe-sql-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.snet_pe.id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-sql-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_mssql_server.sql_01.id
    is_manual_connection           = false
    subresource_names              = ["sqlServer"]
  }

  private_dns_zone_group {
    name                 = "sql-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.dns_sql.id]
  }
}

# ----------------------------------------------------------------- Private DNS & Endpoint: Key Vault
resource "azurerm_private_dns_zone" "dns_kv" {  
  name                = "dns-kv-${var.project_name}-${var.environment}"
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_kv_link" {
  name                 = "dnslink-kv-${var.project_name}-${var.environment}"
  private_dns_zone_id  = azurerm_private_dns_zone.dns_kv.id
  virtual_network_id   = azurerm_virtual_network.vnet_01.id
  registration_enabled = false
  tags                 = local.tags
}

resource "azurerm_private_endpoint" "pe_kv" {
  name                = "pe-kv-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.snet_pe.id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-kv-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_key_vault.kv_01.id
    is_manual_connection           = false
    subresource_names              = ["Vault"]
  }

  private_dns_zone_group {
    name                 = "kv-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.dns_kv.id]
  }
}
