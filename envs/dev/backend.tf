terraform {
  # Configuración parcial: los valores van en backend.hcl (ver backend.hcl.example).
  #   terraform init -backend-config=backend.hcl
  backend "azurerm" {
    resource_group_name  = "rg-planilla-centralus"
    storage_account_name = "saplanillai1667h"
    container_name       = "sc-planilla-centralus"
    key                  = "dev.tfstate"
    #acr_login_server = "acrplanillacentralus.azurecr.io"
  }
}
