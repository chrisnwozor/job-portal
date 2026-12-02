# WHO AM I (the account running Terraform)
data "azurerm_client_config" "current" {}

# THE VAULT
resource "azurerm_key_vault" "main" {
  name                       = "kv-jobportal-cn742${local.name_suffix}"
  location                   = azurerm_resource_group.lz.location
  resource_group_name        = azurerm_resource_group.lz.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = false
  tags                       = local.common_tags
}

# ME: allowed to write secrets
resource "azurerm_role_assignment" "me_kv" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# THE SECRET
resource "azurerm_key_vault_secret" "db_password" {
  name         = "db-admin-password"
  value        = var.db_admin_password
  key_vault_id = azurerm_key_vault.main.id
  depends_on   = [azurerm_role_assignment.me_kv]
}

# vm-web: allowed to READ secrets only
resource "azurerm_role_assignment" "web_kv" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.web.identity[0].principal_id
}