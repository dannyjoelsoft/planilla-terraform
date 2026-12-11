terraform {
  # Configuración parcial: los valores van en backend.hcl (ver backend.hcl.example).
  #   terraform init -backend-config=backend.hcl
  backend "azurerm" {
    resource_group_name  = "rg-planilla-westcentralus"
    storage_account_name = "saplanillavk4unk"
    container_name       = "sc-planilla-westcentralus"
    key                   = "dev/terraform.tfstate"
  }
}
