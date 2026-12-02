variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "canadacentral"
}

variable "project_name" {
  description = "Project name used in tags"
  type        = string
  default     = "landing-zone-tf"
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-landing-zone-tf"
}

variable "admin_username" {
  description = "Admin username for VMs"
  type        = string
  default     = "azureadmin"
}

variable "admin_password" {
  description = "Admin password for VMs"
  type        = string
  sensitive   = true
}

variable "enable_lock" {
  description = "Protect the resource group from deletion"
  type        = bool
  default     = false
}

variable "db_admin_password" {
  description = "PostgreSQL admin password"
  type        = string
  sensitive   = true
}

variable "letsencrypt_email" {
  description = "Email for Let's Encrypt expiry notices"
  type        = string
}

variable "letsencrypt_staging" {
  description = "true = test certificates (no rate limit, browser warning)"
  type        = bool
  default     = false
}


variable "environment" {
  type    = string
  default = "dev"
}

variable "hub_address_space" {
  type    = string
  default = "10.0.0.0/16"
}

variable "app_address_space" {
  type    = string
  default = "10.1.0.0/16"
}

variable "data_address_space" {
  type    = string
  default = "10.2.0.0/16"
}