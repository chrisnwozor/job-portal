locals {
  common_tags = {
    project = var.project_name
  }
}

resource "azurerm_resource_group" "lz" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags

}
