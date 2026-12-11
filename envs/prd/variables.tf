variable "environment" {
  description = "Nombre del entorno de despliegue."
  type        = string
  default     = "prd"
}

variable "subscription_id" {
  description = "ID de la suscripción de Azure."
  type        = string
  default     = "fb43b264-0668-4249-8590-cfc8cfd5dd2e"
}

variable "location" {
  description = "Región de Azure para los recursos del entorno."
  type        = string
  default     = "westcentralus"
}

variable "project_name" {
  description = "Identificador corto del proyecto usado en los nombres de los recursos."
  type        = string
  default     = "planilla"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,12}$", var.project_name))
    error_message = "project_name debe contener de 3 a 12 letras minúsculas, números o guiones."
  }
}

variable "departamento" {
  description = "Nombre del departamento que despliega."
  type        = string
  default     = "TI"
}

variable "creadopor" {
  description = "Nombre del autor que despliega."
  type        = string
  default     = "Danny Fernández, Wilfredo Leon, Jesús Abregu"
}

variable "admin_login" {
  description = "Prefijo del usuario administrador de Azure SQL Server."
  type        = string
  default     = "admin"
}

variable "database_name" {
  description = "Prefijo del nombre de la base de datos en Azure SQL."
  type        = string
  default      = "planilla"
}

variable "sku_name" {
  description = "SKU de Azure SQL Database (ej. Basic, S0)."
  type        = string
  default      = "S0"
}

variable "max_size_gb" {
  description = "Tamaño máximo en GB para la base de datos."
  type        = number
  default     = 10
}

variable "admin_email" {
  description = "Correo del usuario administrador inicial que crea el seed."
  type        = string
  default     = "admin@padova.local"
}

variable "storage_replication_type" {
  description = "Tipo de replicación de la Storage Account para archivos (LRS, GRS, etc.)."
  type        = string
  default     = "LRS"
}

variable "api_image_name" {
  description = "Nombre y tag de la imagen del backend en ACR (ej. planilla-api:v1)."
  type        = string
  default     = "planilla-api-prd:v1"
}

variable "web_image_name" {
  description = "Nombre y tag de la imagen del frontend en ACR (ej. planilla-web:prd-v1)."
  type        = string
  default     = "planilla-web-prd:v1"
}

variable "api_cpu" {
  description = "CPU asignada al contenedor API."
  type        = number
  default     = 0.5
}

variable "api_memory" {
  description = "Memoria asignada al contenedor API."
  type        = string
  default     = "1Gi"
}

variable "api_min_replicas" {
  description = "Mínimo de réplicas del Container App API."
  type        = number
  default     = 1
}

variable "api_max_replicas" {
  description = "Máximo de réplicas del Container App API."
  type        = number
  default     = 1
}

variable "web_cpu" {
  description = "CPU asignada al contenedor Web."
  type        = number
  default     = 0.5
}

variable "web_memory" {
  description = "Memoria asignada al contenedor Web."
  type        = string
  default     = "1Gi"
}

variable "web_min_replicas" {
  description = "Mínimo de réplicas del Container App Web."
  type        = number
  default     = 1
}

variable "web_max_replicas" {
  description = "Máximo de réplicas del Container App Web."
  type        = number
  default     = 3
}

variable "vnet_address_space" {
  description = "Bloque CIDR /16 para la Virtual Network del entorno."
  type        = string
  default     = "10.40.0.0/16"

  validation {
    condition     = can(cidrhost(var.vnet_address_space, 0))
    error_message = "vnet_address_space debe ser un bloque CIDR válido (ej. 10.40.0.0/16)."
  }
}

variable "sql_public_network_access_enabled" {
  description = "Habilita acceso público a Azure SQL Server (false para usar solo el Private Endpoint)."
  type        = bool
  default     = false
}

variable "kv_public_network_access_enabled" {
  description = "Habilita acceso público a Key Vault (true permite que Terraform local gestione secretos; Container Apps usa el Private Endpoint)."
  type        = bool
  default     = true
}
