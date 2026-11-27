variable "name" {
  description = "Nombre global del servidor SQL Server."
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "admin_login" {
  type    = string
  default = "planilla_admin"
}

variable "database_name" {
  type    = string
  default = "planilla"
}

variable "sku_name" {
  description = "SKU de Azure SQL Database (ej. Basic, S0)."
  type        = string
  default     = "Basic"
}

variable "max_size_gb" {
  description = "Tamaño máximo en GB para la base de datos."
  type        = number
  default     = 2
}

variable "tags" {
  type    = map(string)
  default = {}
}
