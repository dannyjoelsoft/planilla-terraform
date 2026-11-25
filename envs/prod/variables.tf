variable "subscription_id" {
  description = "ID de la suscripción de Azure."
  type        = string
}

variable "environment" {
  description = "Nombre corto del entorno (dev, prod)."
  type        = string
  default     = "prod"
}

variable "location" {
  type    = string
  default = "eastus2"
}

variable "address_space" {
  description = "CIDR /16 de la VNet del entorno."
  type        = string
  default     = "10.30.0.0/16"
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
  default = "GP_Standard_D2ds_v5"
}

variable "db_backup_retention_days" {
  type    = number
  default = 14
}

variable "storage_replication_type" {
  type    = string
  default = "ZRS"
}

variable "kv_purge_protection" {
  type    = bool
  default = true
}

variable "api_min_replicas" {
  type    = number
  default = 1
}

variable "api_max_replicas" {
  type    = number
  default = 3
}

variable "web_min_replicas" {
  type    = number
  default = 1
}

variable "web_max_replicas" {
  type    = number
  default = 3
}

variable "tags" {
  type    = map(string)
  default = {}
}
