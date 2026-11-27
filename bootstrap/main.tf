terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

resource "azurerm_resource_group" "rg_01" {
  name     = "rg-${var.project_name}-${var.location}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_storage_account" "sa_01" {
  name                            = "sa${var.project_name}${random_string.rs_suffix.result}"
  resource_group_name             = azurerm_resource_group.rg_01.name
  location                        = azurerm_resource_group.rg_01.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 30
    }
  }
}

resource "azurerm_storage_container" "sc_01" {
  name                  = "sc-${var.project_name}-${var.location}"
  storage_account_id    = azurerm_storage_account.sa_01.id
  container_access_type = "private"
}
