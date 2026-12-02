locals {
  common_tags = {
    project     = var.project_name
    environment = var.environment
  }

  # every environment adds its own name: -dev, -prod
  name_suffix = "-${var.environment}"
}

resource "azurerm_resource_group" "lz" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags

}
