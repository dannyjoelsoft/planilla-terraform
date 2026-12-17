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

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = true
      recover_soft_deleted_key_vaults = true
    }
  }
  subscription_id = var.subscription_id
}

module "env" {
  source = "../../modules/planilla_env"

  environment                       = var.environment
  location                          = var.location
  project_name                      = var.project_name
  departamento                      = var.departamento
  creadopor                         = var.creadopor
  admin_login                       = var.admin_login
  database_name                     = var.database_name
  sku_name                          = var.sku_name
  max_size_gb                       = var.max_size_gb
  admin_email                       = var.admin_email
  storage_replication_type          = var.storage_replication_type
  api_image_name                    = var.api_image_name
  web_image_name                    = var.web_image_name
  api_cpu                           = var.api_cpu
  api_memory                        = var.api_memory
  api_min_replicas                  = var.api_min_replicas
  api_max_replicas                  = var.api_max_replicas
  web_cpu                           = var.web_cpu
  web_memory                        = var.web_memory
  web_min_replicas                  = var.web_min_replicas
  web_max_replicas                  = var.web_max_replicas
  vnet_address_space                = var.vnet_address_space
  shared_environment_name           = var.shared_environment_name
  sql_public_network_access_enabled = var.sql_public_network_access_enabled
  kv_public_network_access_enabled  = var.kv_public_network_access_enabled
}
