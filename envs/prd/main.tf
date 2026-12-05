terraform {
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

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
  subscription_id = var.subscription_id
}

data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "shared" {
  name = "rg-${var.project_name}-${var.location}"
}

data "azurerm_container_registry" "acr" {
  name                = "acr${var.project_name}${var.location}"
  resource_group_name = data.azurerm_resource_group.shared.name
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${var.project_name}-${var.location}-${var.environment}"
  location = var.location
  tags     = local.tags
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
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags                = local.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = data.azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.uai_01.principal_id
}
