resource "azurerm_virtual_network" "vnet_01" {
  count               = local.create_shared_infra ? 1 : 0
  name                = "vnet-${var.project_name}-${var.location}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  address_space       = [var.vnet_address_space]
  tags                = local.tags

  lifecycle {
    precondition {
      condition     = var.vnet_address_space != null
      error_message = "vnet_address_space es obligatorio cuando shared_environment_name es null."
    }
  }
}

data "azurerm_virtual_network" "vnet_shared" {
  count               = local.create_shared_infra ? 0 : 1
  name                = "vnet-${var.project_name}-${var.location}-${var.shared_environment_name}"
  resource_group_name = data.azurerm_resource_group.main.name
}

# Subred /23 delegada al Container Apps Environment (Workload Profiles - Consumption).
resource "azurerm_subnet" "snet_cae" {
  count                = local.create_shared_infra ? 1 : 0
  name                 = "snet-cae-${var.project_name}-${var.environment}"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.vnet_01[0].name
  address_prefixes     = var.vnet_address_space != null ? [cidrsubnet(var.vnet_address_space, 7, 0)] : []

  delegation {
    name = "cae-delegation"

    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}

data "azurerm_subnet" "snet_cae_shared" {
  count                = local.create_shared_infra ? 0 : 1
  name                 = "snet-cae-${var.project_name}-${var.shared_environment_name}"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = data.azurerm_virtual_network.vnet_shared[0].name
}

# Subred /24 dedicada a Private Endpoints (SQL Server y Key Vault).
resource "azurerm_subnet" "snet_pe" {
  count                             = local.create_shared_infra ? 1 : 0
  name                              = "snet-pe-${var.project_name}-${var.environment}"
  resource_group_name               = data.azurerm_resource_group.main.name
  virtual_network_name              = azurerm_virtual_network.vnet_01[0].name
  address_prefixes                  = var.vnet_address_space != null ? [cidrsubnet(var.vnet_address_space, 8, 2)] : []
  private_endpoint_network_policies = "Disabled"
}

data "azurerm_subnet" "snet_pe_shared" {
  count                = local.create_shared_infra ? 0 : 1
  name                 = "snet-pe-${var.project_name}-${var.shared_environment_name}"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = data.azurerm_virtual_network.vnet_shared[0].name
}

# ----------------------------------------------------------------- Private DNS & Endpoint: SQL
resource "azurerm_private_dns_zone" "dns_sql" {
  count               = local.create_shared_infra ? 1 : 0
  name                = "privatelink.database.windows.net"
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = local.tags
}

data "azurerm_private_dns_zone" "dns_sql_shared" {
  count               = local.create_shared_infra ? 0 : 1
  name                = "privatelink.database.windows.net"
  resource_group_name = data.azurerm_resource_group.main.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_sql_link" {
  count                = local.create_shared_infra ? 1 : 0
  name                 = "dns-sql-link-${var.project_name}-${var.environment}"
  private_dns_zone_id  = azurerm_private_dns_zone.dns_sql[0].id
  virtual_network_id   = azurerm_virtual_network.vnet_01[0].id
  registration_enabled = false
  tags                 = local.tags
}

resource "azurerm_private_endpoint" "pe_sql" {
  name                = "pe-sql-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  subnet_id           = local.pe_subnet_id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-sql-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_mssql_server.sql_01.id
    is_manual_connection           = false
    subresource_names              = ["sqlServer"]
  }

  private_dns_zone_group {
    name                 = "sql-dns-zone-group"
    private_dns_zone_ids = [local.dns_sql_id]
  }
}

# ----------------------------------------------------------------- Private DNS & Endpoint: Key Vault
resource "azurerm_private_dns_zone" "dns_kv" {
  count               = local.create_shared_infra ? 1 : 0
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = local.tags
}

data "azurerm_private_dns_zone" "dns_kv_shared" {
  count               = local.create_shared_infra ? 0 : 1
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = data.azurerm_resource_group.main.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_kv_link" {
  count                = local.create_shared_infra ? 1 : 0
  name                 = "dnslink-kv-${var.project_name}-${var.environment}"
  private_dns_zone_id  = azurerm_private_dns_zone.dns_kv[0].id
  virtual_network_id   = azurerm_virtual_network.vnet_01[0].id
  registration_enabled = false
  tags                 = local.tags
}

resource "azurerm_private_endpoint" "pe_kv" {
  name                = "pe-kv-${var.project_name}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  subnet_id           = local.pe_subnet_id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-kv-${var.project_name}-${var.environment}"
    private_connection_resource_id = azurerm_key_vault.kv_01.id
    is_manual_connection           = false
    subresource_names              = ["Vault"]
  }

  private_dns_zone_group {
    name                 = "kv-dns-zone-group"
    private_dns_zone_ids = [local.dns_kv_id]
  }
}
