terraform {
  # Configuración parcial: los valores van en backend.hcl.
  #   terraform init -backend-config=backend.hcl
  backend "azurerm" {
    resource_group_name  = "rg-planilla-centralus"
    storage_account_name = "saplanillai1667h"
    container_name       = "sc-planilla-centralus"
    key                  = "prd/terraform.tfstate"
  }
}
