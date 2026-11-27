resource "random_password" "rp_01" {
  length           = 32
  special          = true
  override_special = "!#$%&*-_=+?"
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
}

resource "azurerm_mssql_server" "sql_01" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  version                       = "12.0"
  administrator_login           = var.admin_login
  administrator_login_password  = random_password.rp_01.result
  minimum_tls_version           = "1.2"
  public_network_access_enabled = true
  tags                          = var.tags
}

resource "azurerm_mssql_firewall_rule" "sqlfr_01" {
  name             = "AllowAllWindowsAzureIps"
  server_id        = azurerm_mssql_server.sql_01.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_mssql_database" "sqldb_01" {
  name        = var.database_name
  server_id   = azurerm_mssql_server.sql_01.id
  collation   = "SQL_Latin1_General_CP1_CI_AS"
  sku_name    = var.sku_name
  max_size_gb = var.max_size_gb
  tags        = var.tags
}
