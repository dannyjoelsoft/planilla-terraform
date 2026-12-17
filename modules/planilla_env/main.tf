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

locals {
  tags = {
    project      = var.project_name
    environment  = var.environment
    managed_by   = var.creadopor
    departamento = var.departamento
  }

  create_shared_infra = var.shared_environment_name == null

  vnet_id       = local.create_shared_infra ? azurerm_virtual_network.vnet_01[0].id : data.azurerm_virtual_network.vnet_shared[0].id
  vnet_name     = local.create_shared_infra ? azurerm_virtual_network.vnet_01[0].name : data.azurerm_virtual_network.vnet_shared[0].name
  aca_subnet_id = local.create_shared_infra ? azurerm_subnet.snet_cae[0].id : data.azurerm_subnet.snet_cae_shared[0].id
  pe_subnet_id  = local.create_shared_infra ? azurerm_subnet.snet_pe[0].id : data.azurerm_subnet.snet_pe_shared[0].id
  dns_sql_id    = local.create_shared_infra ? azurerm_private_dns_zone.dns_sql[0].id : data.azurerm_private_dns_zone.dns_sql_shared[0].id
  dns_kv_id     = local.create_shared_infra ? azurerm_private_dns_zone.dns_kv[0].id : data.azurerm_private_dns_zone.dns_kv_shared[0].id

  law_name           = local.create_shared_infra ? azurerm_log_analytics_workspace.law_01[0].name : data.azurerm_log_analytics_workspace.law_shared[0].name
  cae_id             = local.create_shared_infra ? azurerm_container_app_environment.cae_01[0].id : data.azurerm_container_app_environment.cae_shared[0].id
  cae_name           = local.create_shared_infra ? azurerm_container_app_environment.cae_01[0].name : data.azurerm_container_app_environment.cae_shared[0].name
  cae_default_domain = local.create_shared_infra ? azurerm_container_app_environment.cae_01[0].default_domain : data.azurerm_container_app_environment.cae_shared[0].default_domain
  cae_storage_name   = local.create_shared_infra ? "storage" : "storage-${var.environment}"

  web_app_name = "ca-${var.project_name}-web-${var.environment}"
  api_app_name = "ca-${var.project_name}-api-${var.environment}"

  web_app_url      = "https://${local.web_app_name}.${local.cae_default_domain}"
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
