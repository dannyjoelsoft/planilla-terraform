resource "random_string" "kv_suffix" {
  length  = 4
  special = false
  upper   = false
}

resource "random_password" "jwt_secret_key" {
  length           = 64
  special          = true
  override_special = "!#$%&*-_=+?"
  min_upper        = 4
  min_lower        = 4
  min_numeric      = 4
  min_special      = 4
}

resource "azurerm_key_vault" "kv_01" {
  name                          = "kv-${var.project_name}-${var.environment}-${random_string.kv_suffix.result}"
  location                      = data.azurerm_resource_group.main.location
  resource_group_name           = data.azurerm_resource_group.main.name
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

resource "azurerm_role_assignment" "kv_uai_secrets_user" {
  scope                = azurerm_key_vault.kv_01.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.uai_01.principal_id
}

resource "azurerm_key_vault_secret" "sql_admin_password" {
  name         = "sql-admin-password"
  value        = random_password.sql_admin_password.result
  key_vault_id = azurerm_key_vault.kv_01.id

  depends_on = [azurerm_role_assignment.kv_deployer_officer]
}

resource "azurerm_key_vault_secret" "sql_connection_string" {
  name         = "sql-connection-string"
  value        = "Server=tcp:${azurerm_mssql_server.sql_01.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.sqldb_01.name};Persist Security Info=False;User ID=${azurerm_mssql_server.sql_01.administrator_login};Password=${random_password.sql_admin_password.result};MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
  key_vault_id = azurerm_key_vault.kv_01.id

  depends_on = [azurerm_role_assignment.kv_deployer_officer]
}

resource "azurerm_key_vault_secret" "jwt_secret_key" {
  name         = "jwt-secret-key"
  value        = random_password.jwt_secret_key.result
  key_vault_id = azurerm_key_vault.kv_01.id

  depends_on = [azurerm_role_assignment.kv_deployer_officer]
}
