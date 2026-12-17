output "resource_group_name" {
  value = module.env.resource_group_name
}

output "acr_login_server" {
  value = module.env.acr_login_server
}

output "key_vault_name" {
  value = module.env.key_vault_name
}

output "key_vault_uri" {
  value = module.env.key_vault_uri
}

output "storage_account_name" {
  value = module.env.storage_account_name
}

output "storage_share_name" {
  value = module.env.storage_share_name
}

output "log_analytics_workspace_name" {
  value = module.env.log_analytics_workspace_name
}

output "container_app_environment_name" {
  value = module.env.container_app_environment_name
}

output "web_container_app_name" {
  value = module.env.web_container_app_name
}

output "web_app_url" {
  value = module.env.web_app_url
}

output "api_container_app_name" {
  value = module.env.api_container_app_name
}

output "api_internal_url" {
  value = module.env.api_internal_url
}

output "mssql_server_name" {
  value = module.env.mssql_server_name
}

output "mssql_server_fqdn" {
  value = module.env.mssql_server_fqdn
}

output "mssql_database_name" {
  value = module.env.mssql_database_name
}

output "administrator_login_name" {
  value = module.env.administrator_login_name
}

output "admin_email" {
  value = module.env.admin_email
}

output "admin_password" {
  description = "Clave del admin inicial: terraform output -raw admin_password"
  value       = module.env.admin_password
  sensitive   = true
}

output "managed_identity_client_id" {
  value = module.env.managed_identity_client_id
}

output "managed_identity_principal_id" {
  value = module.env.managed_identity_principal_id
}

output "vnet_name" {
  value = module.env.vnet_name
}

output "vnet_id" {
  value = module.env.vnet_id
}

output "aca_subnet_id" {
  value = module.env.aca_subnet_id
}

output "private_endpoints_subnet_id" {
  value = module.env.private_endpoints_subnet_id
}

output "sql_private_endpoint_ip" {
  value = module.env.sql_private_endpoint_ip
}

output "kv_private_endpoint_ip" {
  value = module.env.kv_private_endpoint_ip
}
