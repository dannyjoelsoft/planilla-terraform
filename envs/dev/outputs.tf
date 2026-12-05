output "resource_group_name" {
  value = data.azurerm_resource_group.main.name
}

output "acr_login_server" {
  value = data.azurerm_container_registry.acr.login_server
}

output "key_vault_name" {
  value = azurerm_key_vault.kv_01.name
}

output "key_vault_uri" {
  value = azurerm_key_vault.kv_01.vault_uri
}

output "storage_account_name" {
  value = azurerm_storage_account.sa_storage.name
}

output "storage_share_name" {
  value = azurerm_storage_share.storage.name
}

output "log_analytics_workspace_name" {
  value = azurerm_log_analytics_workspace.law_01.name
}

output "container_app_environment_name" {
  value = azurerm_container_app_environment.cae_01.name
}

output "web_container_app_name" {
  value = azurerm_container_app.ca_web.name
}

output "web_app_url" {
  value = local.web_app_url
}

output "api_container_app_name" {
  value = azurerm_container_app.ca_api.name
}

output "api_internal_url" {
  value = local.api_internal_url
}

output "mssql_server_name" {
  value = azurerm_mssql_server.sql_01.name
}

output "mssql_server_fqdn" {
  value = azurerm_mssql_server.sql_01.fully_qualified_domain_name
}

output "mssql_database_name" {
  value = azurerm_mssql_database.sqldb_01.name
}

output "administrator_login_name" {
  value = azurerm_mssql_server.sql_01.administrator_login
}

output "admin_email" {
  value = var.admin_email
}

output "admin_password" {
  description = "Clave del admin inicial: terraform output -raw admin_password"
  value       = random_password.admin_password.result
  sensitive   = true
}

output "managed_identity_client_id" {
  value = azurerm_user_assigned_identity.uai_01.client_id
}

output "managed_identity_principal_id" {
  value = azurerm_user_assigned_identity.uai_01.principal_id
}

output "vnet_name" {
  value = azurerm_virtual_network.vnet_01.name
}

output "vnet_id" {
  value = azurerm_virtual_network.vnet_01.id
}

output "aca_subnet_id" {
  value = azurerm_subnet.snet_cae.id
}

output "private_endpoints_subnet_id" {
  value = azurerm_subnet.snet_pe.id
}

output "sql_private_endpoint_ip" {
  value = azurerm_private_endpoint.pe_sql.private_service_connection[0].private_ip_address
}

output "kv_private_endpoint_ip" {
  value = azurerm_private_endpoint.pe_kv.private_service_connection[0].private_ip_address
}
