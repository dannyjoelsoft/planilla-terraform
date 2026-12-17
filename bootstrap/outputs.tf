output "resource_group_name" {
  value = azurerm_resource_group.tfstate.name
}

output "storage_account_name" {
  value = azurerm_storage_account.tfstate.name
}

output "storage_container_name" {
  value = azurerm_storage_container.tfstate.name
}

output "container_registry_name" {
  value = azurerm_container_registry.acr.name
}

output "acr_login_server" {
  value = azurerm_container_registry.acr.login_server
}

output "backend_hcl" {
  description = "Contenido sugerido para envs/<env>/backend.hcl (ajusta key por ambiente)."
  value       = <<-EOT
    resource_group_name  = "${azurerm_resource_group.tfstate.name}"
    storage_account_name = "${azurerm_storage_account.tfstate.name}"
    container_name       = "${azurerm_storage_container.tfstate.name}"
    key                  = "<env>/terraform.tfstate"
  EOT
}

output "vnet_name" {
  value = azurerm_virtual_network.vnet_01.name
}

output "vnet_id" {
  value = azurerm_virtual_network.vnet_01.id
}

output "private_endpoints_subnet_name" {
  value = azurerm_subnet.snet_pe.name
}

output "private_endpoints_subnet_id" {
  value = azurerm_subnet.snet_pe.id
}

output "mssql_server_name" {
  value = azurerm_mssql_server.sql_01.name
}

output "mssql_server_fqdn" {
  value = azurerm_mssql_server.sql_01.fully_qualified_domain_name
}

output "administrator_login_name" {
  value = azurerm_mssql_server.sql_01.administrator_login
}

output "sql_private_endpoint_ip" {
  value = azurerm_private_endpoint.pe_sql.private_service_connection[0].private_ip_address
}

output "shared_key_vault_name" {
  value = azurerm_key_vault.kv_01.name
}

output "shared_key_vault_uri" {
  value = azurerm_key_vault.kv_01.vault_uri
}
