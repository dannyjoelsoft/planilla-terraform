resource "azurerm_virtual_network" "vm_01" {
  name                = "vnet-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = [var.address_space]
  tags                = var.tags
}

# /23 para el entorno de Container Apps (perfil de carga de trabajo Consumption).
resource "azurerm_subnet" "sn_01" {
  name                 = "snet-${var.compact}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.vm_01.name
  address_prefixes     = [cidrsubnet(var.address_space, 7, 0)]

  delegation {
    name = "container-apps"
    service_delegation {
      name    = "Microsoft.App/environments"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}
