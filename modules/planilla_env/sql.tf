resource "azurerm_mssql_database" "sqldb_01" {
  name        = "sqldb-${var.database_name}-${var.environment}"
  server_id   = data.azurerm_mssql_server.sql_shared.id
  collation   = "SQL_Latin1_General_CP1_CI_AS"
  sku_name    = var.sku_name
  max_size_gb = var.max_size_gb
  tags        = local.tags
}
