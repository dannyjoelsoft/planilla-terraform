output "id" {
  value = azurerm_key_vault.this.id
}

output "name" {
  value = azurerm_key_vault.this.name
}

output "secret_ids" {
  description = "IDs sin versión de los secretos (rotación automática en Container Apps)."
  value       = { for name, secret in azurerm_key_vault_secret.this : name => secret.versionless_id }
}

output "admin_password" {
  value     = random_password.admin.result
  sensitive = true
}
