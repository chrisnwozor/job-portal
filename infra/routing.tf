# ROUTE TABLE APP
resource "azurerm_route_table" "app" {
  name                = "rt-app"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name

  route {
    name                   = "to-data-via-router"
    address_prefix         = module.network.data_address_space
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = module.network.router_ip
  }

  tags = local.common_tags
}

# ATTACH RT-APP -> SNET WEB
resource "azurerm_subnet_route_table_association" "web" {
  subnet_id      = module.network.subnet_web_id
  route_table_id = azurerm_route_table.app.id
}

# ATTACH RT-APP -> SNET API
resource "azurerm_subnet_route_table_association" "api" {
  subnet_id      = module.network.subnet_api_id
  route_table_id = azurerm_route_table.app.id
}

#router table
resource "azurerm_route_table" "data" {
  name                = "rt-data"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name

  route {
    name                   = "to-app-via-router"
    address_prefix         = module.network.app_address_space
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = module.network.router_ip
  }

  tags = local.common_tags

}

#attach rt-data to snet-db
resource "azurerm_subnet_route_table_association" "db" {
  subnet_id      = module.network.subnet_db_id
  route_table_id = azurerm_route_table.data.id
}

# ATTACH RT-APP -> SNET APPSVC
resource "azurerm_subnet_route_table_association" "appsvc" {
  subnet_id      = module.network.subnet_appsvc_id
  route_table_id = azurerm_route_table.app.id
}

# ATTACH RT-DATA -> SNET POSTGRES
resource "azurerm_subnet_route_table_association" "postgres" {
  subnet_id      = module.network.subnet_postgres_id
  route_table_id = azurerm_route_table.data.id
}