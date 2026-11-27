output "id" {
  value = azurerm_key_vault.kv_01.id
}

output "name" {
  value = azurerm_key_vault.kv_01.name
}

output "secret_ids" {
  description = "IDs sin versión de los secretos (rotación automática en Container Apps)."
  value       = { for name, secret in azurerm_key_vault_secret.this : name => secret.versionless_id }
}

output "admin_password" {
  value     = random_password.rp_02.result
  sensitive = true
}
