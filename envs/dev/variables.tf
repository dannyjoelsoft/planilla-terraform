variable "subscription_id" {
  description = "ID de la suscripción de Azure."
  type        = string
}

variable "environment" {
  description = "Nombre corto del entorno (dev, prod)."
  type        = string
  default     = "dev"
}

variable "location" {
  type    = string
  default = "eastus2"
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
  type    = string
  default = "B_Standard_B1ms"
}

variable "db_backup_retention_days" {
  type    = number
  default = 7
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
