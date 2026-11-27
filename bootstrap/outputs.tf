output "resource_group_name" {
  value = azurerm_resource_group.rg_01.name
}

output "storage_account_name" {
  value = azurerm_storage_account.sa_01.name
}

output "container_name" {
  value = azurerm_storage_container.sc_01.name
}

output "backend_hcl" {
  description = "Contenido sugerido para envs/<env>/backend.hcl (cambia key por entorno)."
  value       = <<-EOT
    resource_group_name  = "${azurerm_resource_group.rg_01.name}"
    storage_account_name = "${azurerm_storage_account.sa_01.name}"
    container_name       = "${azurerm_storage_container.sc_01.name}"
    key                  = "${var.project_name}-<env>.tfstate"
  EOT
}
