output "web_fqdn" {
  value = azurerm_container_app.web.ingress[0].fqdn
}

output "api_name" {
  value = azurerm_container_app.api.name
}

output "environment_id" {
  value = azurerm_container_app_environment.this.id
}
