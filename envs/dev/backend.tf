terraform {
  # Configuración parcial: los valores van en backend.hcl (ver backend.hcl.example).
  #   terraform init -backend-config=backend.hcl
  backend "azurerm" {}
}
