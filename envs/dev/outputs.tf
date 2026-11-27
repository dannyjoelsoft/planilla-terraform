output "resource_group_name" {
  value = azurerm_resource_group.rg_01.name
}

output "web_url" {
  description = "URL pública de la aplicación."
  value       = "https://${module.container_apps.web_fqdn}"
}

output "acr_login_server" {
  value = module.registry.login_server
}

output "acr_name" {
  value = module.registry.name
}

output "key_vault_name" {
  value = module.keyvault.name
}

output "admin_email" {
  value = var.admin_email
}

output "admin_password" {
  description = "Clave del admin inicial: terraform output -raw admin_password"
  value       = module.keyvault.admin_password
  sensitive   = true
}
