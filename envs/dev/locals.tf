resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

locals {
  name_prefix = "${var.project_name}-${var.environment}-${var.location}"
  # Nombres globales sin guiones (ACR, Storage) con sufijo aleatorio.
  compact = "${var.project_name}${var.environment}${random_string.suffix.result}"
  tags = merge({
    # app        = "planilla-web"
    # env        = var.environment
    # managed_by = "terraform"
    project      = var.project_name
    environment  = var.environment
    managed_by   = var.creadopor
    departamento = var.departamento

  }, var.tags)
}