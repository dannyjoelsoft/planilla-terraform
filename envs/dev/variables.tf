variable "environment" {
  description = "Nombre del entorno de despliegue."
  type        = string
  default     = "dev"
}

variable "subscription_id" {
  description = "ID de la suscripción de Azure."
  type        = string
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

variable "api_image_name" {
  description = "Nombre y tag de la imagen del backend en ACR (ej. monolitomodular:latest)."
  type        = string
  default     = "monolitomodular:latest"
}

variable "web_image_name" {
  description = "Nombre y tag de la imagen del frontend en ACR (ej. marisys:latest)."
  type        = string
  default     = "marisys:latest"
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
  default     = 2
}

variable "web_cpu" {
  description = "CPU asignada al contenedor Web."
  type        = number
  default     = 0.25
}

variable "web_memory" {
  description = "Memoria asignada al contenedor Web."
  type        = string
  default     = "0.5Gi"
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

variable "api_aspnetcore_environment" {
  description = "Valor de ASPNETCORE_ENVIRONMENT para la API."
  type        = string
  default     = "Development"
}

variable "database_auto_initialize" {
  description = "Habilita Database__AutoInitialize al iniciar MM.Api."
  type        = bool
  default     = true
}

variable "jwt_issuer" {
  description = "Emisor JWT (JwtSettings__Issuer)."
  type        = string
  default     = "BackendMonolito"
}

variable "jwt_audience" {
  description = "Audiencia JWT (JwtSettings__Audience)."
  type        = string
  default     = "BackendMonolitoClient"
}

variable "vnet_address_space" {
  description = "Bloque CIDR /16 para la Virtual Network del entorno."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vnet_address_space, 0))
    error_message = "vnet_address_space debe ser un bloque CIDR válido (ej. 10.20.0.0/16)."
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
