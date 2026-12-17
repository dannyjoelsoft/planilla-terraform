resource "random_password" "sql_admin_password" {
  length           = 32
  special          = true
  override_special = "!#$%&*-_=+?"
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
}

resource "azurerm_mssql_server" "sql_01" {
  name                          = "sql-${var.project_name}-${var.location}-${var.environment}"
  resource_group_name           = data.azurerm_resource_group.main.name
  location                      = data.azurerm_resource_group.main.location
  version                       = "12.0"
  administrator_login           = "${var.admin_login}-${var.environment}"
  administrator_login_password  = random_password.sql_admin_password.result
  minimum_tls_version           = "1.2"
  public_network_access_enabled = var.sql_public_network_access_enabled
  tags                          = local.tags
}

resource "azurerm_mssql_firewall_rule" "sqlfr_01" {
  count            = var.sql_public_network_access_enabled ? 1 : 0
  name             = "AllowAllWindowsAzureIps"
  server_id        = azurerm_mssql_server.sql_01.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_mssql_database" "sqldb_01" {
  name        = "sqldb-${var.database_name}-${var.environment}"
  server_id   = azurerm_mssql_server.sql_01.id
  collation   = "SQL_Latin1_General_CP1_CI_AS"
  sku_name    = var.sku_name
  max_size_gb = var.max_size_gb
  tags        = local.tags
}
