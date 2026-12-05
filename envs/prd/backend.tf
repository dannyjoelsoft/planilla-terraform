terraform {
  # Configuración parcial: los valores van en backend.hcl.
  #   terraform init -backend-config=backend.hcl
  backend "azurerm" {}
}
