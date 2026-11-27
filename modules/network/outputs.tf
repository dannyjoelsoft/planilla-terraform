output "vnet_id" {
  value = azurerm_virtual_network.vm_01.id
}

output "aca_subnet_id" {
  value = azurerm_subnet.sn_01.id
}
