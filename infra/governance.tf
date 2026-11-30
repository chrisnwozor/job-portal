data "azurerm_policy_definition" "allowed_locations" {
  display_name = "Allowed locations"
}

resource "azurerm_resource_group_policy_assignment" "canada_only" {
  name                 = "allow-canada-only"
  resource_group_id    = azurerm_resource_group.lz.id
  policy_definition_id = data.azurerm_policy_definition.allowed_locations.id

  parameters = jsonencode({
    listOfAllowedLocations = { value = ["canadacentral", "canadaeast"] }
  })
}



data "azurerm_policy_definition" "require_tag" {
  display_name = "Require a tag on resources"
}

resource "azurerm_resource_group_policy_assignment" "require_project_tag" {
  name                 = "require-project-tag"
  resource_group_id    = azurerm_resource_group.lz.id
  policy_definition_id = data.azurerm_policy_definition.require_tag.id
  enforce              = false

  parameters = jsonencode({
    tagName = { value = "project" }
  })
}

resource "azurerm_management_lock" "rg" {
  count      = var.enable_lock ? 1 : 0
  name       = "no-delete-landing-zone"
  scope      = azurerm_resource_group.lz.id
  lock_level = "CanNotDelete"
  notes      = "Protects landing zone from accidental deletion"
}