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

variable "admin_login" {
  description = "Prefijo del usuario administrador de Azure SQL Server."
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

variable "vnet_address_space" {
  description = "Bloque CIDR /16 para la Virtual Network del entorno (requerido si shared_environment_name es null)."
  type        = string
  default     = null

  validation {
    condition     = var.vnet_address_space == null ? true : can(cidrhost(var.vnet_address_space, 0))
    error_message = "vnet_address_space debe ser un bloque CIDR válido (ej. 10.20.0.0/16)."
  }
}

variable "shared_environment_name" {
  description = "Nombre del entorno dueño del Container Apps Environment, VNet y Log Analytics compartidos (ej. \"dev\"). Si es null, el entorno crea los suyos."
  type        = string
  default     = null

  validation {
    condition     = var.shared_environment_name == null ? true : contains(["dev", "qa", "prd"], var.shared_environment_name)
    error_message = "shared_environment_name debe ser dev, qa, prd o null."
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
