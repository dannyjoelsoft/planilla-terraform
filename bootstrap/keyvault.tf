resource "random_string" "kv_suffix" {
  length  = 4
  special = false
  upper   = false
}

resource "azurerm_key_vault" "kv_01" {
  name                          = "kv-${var.project_name}-shr-${random_string.kv_suffix.result}"
  location                      = azurerm_resource_group.tfstate.location
  resource_group_name           = azurerm_resource_group.tfstate.name
  tenant_id                     = data.azurerm_client_config.current.tenant_id
  sku_name                      = "standard"
  rbac_authorization_enabled    = true
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false
  public_network_access_enabled = var.kv_public_network_access_enabled
  tags                          = local.tags
}

resource "azurerm_role_assignment" "kv_deployer_officer" {
  scope                = azurerm_key_vault.kv_01.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "azurerm_key_vault_secret" "sql_admin_password" {
  name         = "sql-admin-password"
  value        = random_password.sql_admin_password.result
  key_vault_id = azurerm_key_vault.kv_01.id

  depends_on = [azurerm_role_assignment.kv_deployer_officer]
}
