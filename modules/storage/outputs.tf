output "account_name" {
  value = azurerm_storage_account.sa_01.name
}

output "primary_access_key" {
  value     = azurerm_storage_account.sa_01.primary_access_key
  sensitive = true
}

output "share_name" {
  value = azurerm_storage_share.this.name
}
