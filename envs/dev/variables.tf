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

variable "environment" {
  description = "Nombre del entorno de despliegue."
  type        = string
}

variable "departamento" {
  description = "Nombre del departamento que despliegue."
  type        = string
}

variable "creadopor" {
  description = "Nombre del autor que despliegue."
  type        = string
}

variable "address_space" {
  description = "CIDR /16 de la VNet del entorno."
  type        = string
  default     = "10.20.0.0/16"
}

variable "admin_email" {
  description = "Email del administrador inicial que crea el seed."
  type        = string
}

variable "api_image_tag" {
  description = "Tag de la imagen planilla-api en el ACR."
  type        = string
}

variable "web_image_tag" {
  description = "Tag de la imagen planilla-web en el ACR."
  type        = string
}

variable "db_sku_name" {
  description = "SKU de Azure SQL Database para el entorno dev."
  type        = string
  default     = "Basic"
}

variable "storage_replication_type" {
  type    = string
  default = "LRS"
}

variable "kv_purge_protection" {
  type    = bool
  default = false
}

variable "api_min_replicas" {
  type    = number
  default = 0
}

variable "api_max_replicas" {
  type    = number
  default = 1
}

variable "web_min_replicas" {
  type    = number
  default = 0
}

variable "web_max_replicas" {
  type    = number
  default = 1
}

variable "tags" {
  type    = map(string)
  default = {}
}
