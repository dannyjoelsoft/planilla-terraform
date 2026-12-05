resource "random_string" "st_suffix" {
  length  = 4
  special = false
  upper   = false
}

resource "azurerm_storage_account" "sa_storage" {
  name                            = "st${replace(var.project_name, "-", "")}${var.environment}${random_string.st_suffix.result}"
  resource_group_name             = data.azurerm_resource_group.main.name
  location                        = data.azurerm_resource_group.main.location
  account_tier                    = "Standard"
  account_replication_type        = var.storage_replication_type
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = local.tags
}

resource "azurerm_storage_share" "storage" {
  name               = "storage"
  storage_account_id = azurerm_storage_account.sa_storage.id
  quota              = 5
}

resource "azurerm_container_app_environment_storage" "files" {
  name                         = "storage"
  container_app_environment_id = azurerm_container_app_environment.cae_01.id
  account_name                 = azurerm_storage_account.sa_storage.name
  share_name                   = azurerm_storage_share.storage.name
  access_key                   = azurerm_storage_account.sa_storage.primary_access_key
  access_mode                  = "ReadWrite"
}
