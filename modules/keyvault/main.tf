data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "kv_01" {
  name                       = var.name
  resource_group_name        = var.resource_group_name
  location                   = var.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  purge_protection_enabled   = var.purge_protection_enabled
  soft_delete_retention_days = 7
  tags                       = var.tags
}

# Permite a quien ejecuta Terraform escribir los secretos.
resource "azurerm_role_assignment" "ra_kvso_01" {
  scope                = azurerm_key_vault.kv_01.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

resource "random_password" "rp_jwt_access" {
  length  = 64
  special = false
}

resource "random_password" "rp_jwt_refresh" {
  length  = 64
  special = false
}

resource "random_password" "rp_02" {
  length           = 24
  special          = true
  override_special = "-_.!"
}

locals {
  secret_values = {
    "DATABASE-URL"       = var.database_url
    "JWT-ACCESS-SECRET"  = random_password.rp_jwt_access.result
    "JWT-REFRESH-SECRET" = random_password.rp_jwt_refresh.result
    "ADMIN-PASSWORD"     = random_password.rp_02.result
  }
}

resource "azurerm_key_vault_secret" "this" {
  # Las claves no son sensibles; los valores se buscan en el mapa.
  for_each = toset(["DATABASE-URL", "JWT-ACCESS-SECRET", "JWT-REFRESH-SECRET", "ADMIN-PASSWORD"])

  name         = each.key
  value        = local.secret_values[each.key]
  key_vault_id = azurerm_key_vault.kv_01.id

  depends_on = [azurerm_role_assignment.ra_kvso_01]
}
