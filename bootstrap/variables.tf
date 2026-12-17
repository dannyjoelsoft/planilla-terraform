variable "subscription_id" {
  description = "ID de la suscripción de Azure."
  type        = string
}

variable "location" {
  description = "Región de Azure para el estado remoto."
  type        = string
}

variable "project_name" {
  description = "Identificador corto del proyecto usado en los nombres de los recursos."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{3,12}$", var.project_name))
    error_message = "project_name debe contener de 3 a 12 letras minúsculas, números o guiones."
  }
}

variable "departamento" {
  description = "Nombre del departamento que despliega."
  type        = string
}

variable "creadopor" {
  description = "Nombre del autor que despliega."
  type        = string
}

variable "admin_login" {
  description = "Prefijo del usuario administrador del servidor Azure SQL compartido."
  type        = string
  default     = "admin"
}

variable "vnet_address_space" {
  description = "Bloque CIDR /16 para la Virtual Network compartida."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vnet_address_space, 0))
    error_message = "vnet_address_space debe ser un bloque CIDR válido (ej. 10.20.0.0/16)."
  }
}

variable "sql_public_network_access_enabled" {
  description = "Habilita acceso público al Azure SQL Server compartido (false para usar solo el Private Endpoint)."
  type        = bool
  default     = false
}

variable "kv_public_network_access_enabled" {
  description = "Habilita acceso público al Key Vault compartido (true permite que Terraform local/CI gestione y lea sql-admin-password)."
  type        = bool
  default     = true
}
