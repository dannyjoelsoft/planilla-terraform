terraform {
  # Configuración parcial: los valores van en backend.hcl.
  #   terraform init -backend-config=backend.hcl
  backend "azurerm" {
    resource_group_name  = "rg-planilla-westcentralus"
    storage_account_name = "saplanillainypkt"
    container_name       = "sc-planilla-westcentralus"
    key                  = "qa.tfstate"
  }
}
