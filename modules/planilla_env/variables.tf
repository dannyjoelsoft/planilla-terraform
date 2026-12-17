variable "environment" {
  description = "Nombre del entorno de despliegue (dev, qa, prd)."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prd"], var.environment)
    error_message = "environment debe ser dev, qa o prd."
  }
}

variable "location" {
  description = "Región de Azure para los recursos del entorno."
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

variable "database_name" {
  description = "Prefijo del nombre de la base de datos en Azure SQL."
  type        = string
}

variable "sku_name" {
  description = "SKU de Azure SQL Database (ej. Basic, S0)."
  type        = string
}

variable "max_size_gb" {
  description = "Tamaño máximo en GB para la base de datos."
  type        = number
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
  description = "Nombre y tag de la imagen del backend en ACR."
  type        = string
}

variable "web_image_name" {
  description = "Nombre y tag de la imagen del frontend en ACR."
  type        = string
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
  default     = 2
}

variable "cae_subnet_address_prefix" {
  description = "Prefijo CIDR /23 dentro de la VNet compartida para la subred delegada del Container Apps Environment."
  type        = string

  validation {
    condition     = can(cidrhost(var.cae_subnet_address_prefix, 0))
    error_message = "cae_subnet_address_prefix debe ser un bloque CIDR válido (ej. 10.20.0.0/23)."
  }
}

variable "shared_key_vault_name" {
  description = "Nombre del Key Vault compartido creado por el stack bootstrap/ (almacena sql-admin-password)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9-]{3,24}$", var.shared_key_vault_name))
    error_message = "shared_key_vault_name debe tener entre 3 y 24 caracteres alfanumericos o guiones."
  }
}

variable "shared_sql_server_name" {
  description = "Nombre opcional del servidor Azure SQL compartido (por defecto sql-<project_name>-<location>)."
  type        = string
  default     = null
}

variable "kv_public_network_access_enabled" {
  description = "Habilita acceso público a Key Vault (true permite que Terraform local gestione secretos; Container Apps usa el Private Endpoint)."
  type        = bool
  default     = true
}
