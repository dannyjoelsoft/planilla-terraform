resource "random_string" "rs_suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  description   = "Planilla Web"
  suffix       = random_string.rs_suffix.result  
  tags = {
    project      = var.project_name
    managed_by   = var.creadopor
    departamento = var.departamento
  }
}