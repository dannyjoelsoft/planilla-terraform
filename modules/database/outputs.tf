output "fqdn" {
  value = azurerm_mssql_server.sql_01.fully_qualified_domain_name
}

output "database_name" {
  value = azurerm_mssql_database.sqldb_01.name
}

output "database_url" {
  description = "Cadena de conexión para Prisma con SQL Server."
  value       = "sqlserver://${azurerm_mssql_server.sql_01.fully_qualified_domain_name}:1433;database=${azurerm_mssql_database.sqldb_01.name};user=${var.admin_login};password={${random_password.rp_01.result}};encrypt=true;trustServerCertificate=false"
  sensitive   = true
}
