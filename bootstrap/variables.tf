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
  description = "Nombre del departamento que despliegue."
  type        = string  
}

variable "creadopor" {
  description = "Nombre del autor que despliegue."
  type        = string  
}