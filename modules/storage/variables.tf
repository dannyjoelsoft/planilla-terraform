variable "name" {
  description = "Nombre global de la Storage Account (3-24, minúsculas y números)."
  type        = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "replication_type" {
  type    = string
  default = "LRS"
}

variable "share_name" {
  type    = string
  default = "storage"
}

variable "share_quota_gb" {
  type    = number
  default = 50
}

variable "tags" {
  type    = map(string)
  default = {}
}
