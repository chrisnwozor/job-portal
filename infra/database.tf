# PRIVATE PHONE BOOK for the database
resource "azurerm_private_dns_zone" "postgres" {
  name                = "jobportal.private.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.lz.name
  tags                = local.common_tags
}

# Let vnet-data use the phone book
resource "azurerm_private_dns_zone_virtual_network_link" "postgres_data" {
  name                  = "link-postgres-data"
  resource_group_name   = azurerm_resource_group.lz.name
  private_dns_zone_name = azurerm_private_dns_zone.postgres.name
  virtual_network_id    = module.network.vnet_data_id
}

# THE DATABASE SERVER
resource "azurerm_postgresql_flexible_server" "main" {
  name                          = "psql-jobportal-cn${local.name_suffix}"
  location                      = azurerm_resource_group.lz.location
  resource_group_name           = azurerm_resource_group.lz.name
  version                       = "16"
  sku_name                      = "GP_Standard_D2ds_v5"
  storage_mb                    = 32768
  backup_retention_days         = 7
  geo_redundant_backup_enabled  = false
  administrator_login           = "pgadmin"
  administrator_password        = var.db_admin_password
  delegated_subnet_id           = module.network.subnet_postgres_id
  private_dns_zone_id           = azurerm_private_dns_zone.postgres.id
  public_network_access_enabled = false
  tags                          = local.common_tags

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgres_data, azurerm_private_dns_zone_virtual_network_link.postgres_app]

  lifecycle {
    ignore_changes = [zone]
  }
}

# THE DATABASE INSIDE THE SERVER
resource "azurerm_postgresql_flexible_server_database" "app" {
  name      = "jobportal"
  server_id = azurerm_postgresql_flexible_server.main.id
}

# Let vnet-app use the phone book
resource "azurerm_private_dns_zone_virtual_network_link" "postgres_app" {
  name                  = "link-postgres-app"
  resource_group_name   = azurerm_resource_group.lz.name
  private_dns_zone_name = azurerm_private_dns_zone.postgres.name
  virtual_network_id    = module.network.vnet_app_id
}

# ALLOW THE uuid-ossp EXTENSION
resource "azurerm_postgresql_flexible_server_configuration" "extensions" {
  name      = "azure.extensions"
  server_id = azurerm_postgresql_flexible_server.main.id
  value     = "UUID-OSSP"
}

resource "azurerm_postgresql_flexible_server_configuration" "log_statement" {
  name      = "log_statement"
  server_id = azurerm_postgresql_flexible_server.main.id
  value     = "mod"

  depends_on = [azurerm_postgresql_flexible_server_configuration.extensions]
}