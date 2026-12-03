resource "random_string" "rs_suffix" {
  length  = 6
  special = false
  upper   = false
}

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~>3.0"
    }
  }
}

locals {
  suffix = random_string.rs_suffix.result
  tags = {
    project      = var.project_name
    managed_by   = var.creadopor
    departamento = var.departamento
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

resource "azurerm_resource_group" "tfstate" {
  name     = "rg-${var.project_name}-${var.location}"
  location = "westcentralus"
}

resource "azurerm_storage_account" "tfstate" {
  name                            = "sa${var.project_name}${local.suffix}"
  resource_group_name             = azurerm_resource_group.tfstate.name
  location                        = azurerm_resource_group.tfstate.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_storage_container" "tfstate" {
  name                  = "sc-${var.project_name}-${var.location}"
  storage_account_name  = azurerm_storage_account.tfstate.name
  container_access_type = "private"
}

resource "azurerm_container_registry" "acr" {
  name                = "acr${var.project_name}${var.location}"
  resource_group_name = azurerm_resource_group.tfstate.name
  location            = azurerm_resource_group.tfstate.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags
}