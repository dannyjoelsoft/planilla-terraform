variable "subscription_id" {
  description = "ID de la suscripción de Azure."
  type        = string
}

variable "location" {
  description = "Región de Azure para el estado remoto."
  type        = string
  default     = "eastus2"
}

variable "tags" {
  description = "Etiquetas comunes."
  type        = map(string)
  default = {
    app        = "planilla-web"
    managed_by = "terraform"
    purpose    = "tfstate"
  }
}
