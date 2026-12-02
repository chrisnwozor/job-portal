locals {
  common_tags = {
    project     = var.project_name
    environment = var.environment
  }

  # dev keeps the original names; other environments get "-prod" etc.
  name_suffix = var.environment == "dev" ? "" : "-${var.environment}"
}

resource "azurerm_resource_group" "lz" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags

}
