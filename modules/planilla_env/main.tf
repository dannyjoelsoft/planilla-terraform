terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "main" {
  name = "rg-${var.project_name}-${var.location}"
}

data "azurerm_container_registry" "acr" {
  name                = "acr${var.project_name}${var.location}"
  resource_group_name = data.azurerm_resource_group.main.name
}

data "azurerm_virtual_network" "vnet_shared" {
  name                = "vnet-${var.project_name}-${var.location}"
  resource_group_name = data.azurerm_resource_group.main.name
}

data "azurerm_subnet" "snet_pe_shared" {
  name                 = "snet-pe-${var.project_name}"
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = data.azurerm_virtual_network.vnet_shared.name
}

data "azurerm_private_dns_zone" "dns_sql_shared" {
  name                = "privatelink.database.windows.net"
  resource_group_name = data.azurerm_resource_group.main.name
}

data "azurerm_private_dns_zone" "dns_kv_shared" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = data.azurerm_resource_group.main.name
}

data "azurerm_mssql_server" "sql_shared" {
  name                = coalesce(var.shared_sql_server_name, "sql-${var.project_name}-${var.location}")
  resource_group_name = data.azurerm_resource_group.main.name
}

data "azurerm_key_vault" "kv_shared" {
  name                = var.shared_key_vault_name
  resource_group_name = data.azurerm_resource_group.main.name
}

data "azurerm_key_vault_secret" "sql_admin_password" {
  name         = "sql-admin-password"
  key_vault_id = data.azurerm_key_vault.kv_shared.id
}

locals {
  tags = {
    project      = var.project_name
    environment  = var.environment
    managed_by   = var.creadopor
    departamento = var.departamento
  }

  web_app_name = "ca-${var.project_name}-web-${var.environment}"
  api_app_name = "ca-${var.project_name}-api-${var.environment}"

  web_app_url      = "https://${local.web_app_name}.${azurerm_container_app_environment.cae_01.default_domain}"
  api_internal_url = "http://${local.api_app_name}"
}

resource "azurerm_user_assigned_identity" "uai_01" {
  name                = "uai-${var.project_name}-${var.location}-${var.environment}"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  tags                = local.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = data.azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.uai_01.principal_id
}
