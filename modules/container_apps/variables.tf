variable "name_prefix" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "subnet_id" {
  description = "Subnet delegada a Microsoft.App/environments."
  type        = string
}

variable "acr_id" {
  type = string
}

variable "acr_login_server" {
  type = string
}

variable "key_vault_id" {
  type = string
}

variable "secret_ids" {
  description = "Mapa NOMBRE-SECRETO => versionless_id de Key Vault."
  type        = map(string)
}

variable "storage_account_name" {
  type = string
}

variable "storage_share_name" {
  type = string
}

variable "storage_access_key" {
  type      = string
  sensitive = true
}

variable "admin_email" {
  type = string
}

variable "api_image_tag" {
  type = string
}

variable "web_image_tag" {
  type = string
}

variable "api_min_replicas" {
  type    = number
  default = 0
}

variable "api_max_replicas" {
  type    = number
  default = 2
}

variable "web_min_replicas" {
  type    = number
  default = 0
}

variable "web_max_replicas" {
  type    = number
  default = 2
}

variable "tags" {
  type    = map(string)
  default = {}
}
