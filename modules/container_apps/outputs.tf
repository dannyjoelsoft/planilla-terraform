output "web_fqdn" {
  value = azurerm_container_app.ca_web.ingress[0].fqdn
}

output "api_name" {
  value = azurerm_container_app.ca_api.name
}

output "environment_id" {
  value = azurerm_container_app_environment.cae_01.id
}
