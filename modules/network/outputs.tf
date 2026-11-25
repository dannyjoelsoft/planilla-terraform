output "vnet_id" {
  value = azurerm_virtual_network.this.id
}

output "aca_subnet_id" {
  value = azurerm_subnet.aca.id
}

output "pg_subnet_id" {
  value = azurerm_subnet.pg.id
}

output "pg_private_dns_zone_id" {
  value = azurerm_private_dns_zone.pg.id
}

output "pg_dns_link_id" {
  value = azurerm_private_dns_zone_virtual_network_link.pg.id
}
