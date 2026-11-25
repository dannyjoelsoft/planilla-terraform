variable "name" {
  description = "Nombre global del Key Vault (3-24)."
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "database_url" {
  type      = string
  sensitive = true
}

variable "purge_protection_enabled" {
  type    = bool
  default = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
