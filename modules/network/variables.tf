variable "name_prefix" {
  description = "Prefijo de nombres, p.ej. planilla-dev."
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "address_space" {
  description = "CIDR /16 de la VNet."
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
