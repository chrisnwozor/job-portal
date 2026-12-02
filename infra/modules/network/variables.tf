variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "environment" {
  type        = string
  description = "dev or prod - added to every name"
}

variable "hub_address_space" {
  type = string
}

variable "app_address_space" {
  type = string
}

variable "data_address_space" {
  type = string
}

variable "tags" {
  type = map(string)
}