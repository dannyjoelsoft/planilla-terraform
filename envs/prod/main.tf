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
  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }
  subscription_id = var.subscription_id
}

resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

locals {
  name_prefix = "planilla-${var.environment}"
  # Nombres globales sin guiones (ACR, Storage) con sufijo aleatorio.
  compact = "planilla${var.environment}${random_string.suffix.result}"
  tags = merge({
    app        = "planilla-web"
    env        = var.environment
    managed_by = "terraform"
  }, var.tags)
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name_prefix}"
  location = var.location
  tags     = local.tags
}

module "network" {
  source              = "../../modules/network"
  name_prefix         = local.name_prefix
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  address_space       = var.address_space
  tags                = local.tags
}

module "registry" {
  source              = "../../modules/registry"
  name                = "acr${local.compact}"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  sku                 = "Standard"
  tags                = local.tags
}

module "storage" {
  source              = "../../modules/storage"
  name                = "st${local.compact}"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  replication_type    = var.storage_replication_type
  tags                = local.tags
}

module "database" {
  source                = "../../modules/database"
  name                  = "psql-${local.name_prefix}-${random_string.suffix.result}"
  resource_group_name   = azurerm_resource_group.this.name
  location              = var.location
  subnet_id             = module.network.pg_subnet_id
  private_dns_zone_id   = module.network.pg_private_dns_zone_id
  sku_name              = var.db_sku_name
  backup_retention_days = var.db_backup_retention_days
  tags                  = local.tags

  # El servidor necesita el link DNS-VNet creado antes.
  depends_on = [module.network]
}

module "keyvault" {
  source                   = "../../modules/keyvault"
  name                     = "kv-${local.name_prefix}-${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.this.name
  location                 = var.location
  database_url             = module.database.database_url
  purge_protection_enabled = var.kv_purge_protection
  tags                     = local.tags
}

module "container_apps" {
  source               = "../../modules/container_apps"
  name_prefix          = local.name_prefix
  resource_group_name  = azurerm_resource_group.this.name
  location             = var.location
  subnet_id            = module.network.aca_subnet_id
  acr_id               = module.registry.id
  acr_login_server     = module.registry.login_server
  key_vault_id         = module.keyvault.id
  secret_ids           = module.keyvault.secret_ids
  storage_account_name = module.storage.account_name
  storage_share_name   = module.storage.share_name
  storage_access_key   = module.storage.primary_access_key
  admin_email          = var.admin_email
  api_image_tag        = var.api_image_tag
  web_image_tag        = var.web_image_tag
  api_min_replicas     = var.api_min_replicas
  api_max_replicas     = var.api_max_replicas
  web_min_replicas     = var.web_min_replicas
  web_max_replicas     = var.web_max_replicas
  tags                 = local.tags
}
