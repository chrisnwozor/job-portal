# ROUTE TABLE APP
resource "azurerm_route_table" "app" {
  name                = "rt-app"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name

  route {
    name                   = "to-data-via-router"
    address_prefix         = "10.2.0.0/16"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.0.1.4"
  }

  tags = local.common_tags
}

# ATTACH RT-APP -> SNET WEB
resource "azurerm_subnet_route_table_association" "web" {
  subnet_id      = azurerm_subnet.web.id
  route_table_id = azurerm_route_table.app.id
}

# ATTACH RT-APP -> SNET API
resource "azurerm_subnet_route_table_association" "api" {
  subnet_id      = azurerm_subnet.api.id
  route_table_id = azurerm_route_table.app.id
}

#router table
resource "azurerm_route_table" "data" {
  name                = "rt-data"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name

  route {
    name                   = "to-app-via-router"
    address_prefix         = "10.1.0.0/16"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.0.1.4"
  }

  tags = local.common_tags

}

#attach rt-data to snet-db
resource "azurerm_subnet_route_table_association" "db" {
  subnet_id      = azurerm_subnet.db.id
  route_table_id = azurerm_route_table.data.id
}

# ATTACH RT-APP -> SNET APPSVC
resource "azurerm_subnet_route_table_association" "appsvc" {
  subnet_id      = azurerm_subnet.appsvc.id
  route_table_id = azurerm_route_table.app.id
}

# ATTACH RT-DATA -> SNET POSTGRES
resource "azurerm_subnet_route_table_association" "postgres" {
  subnet_id      = azurerm_subnet.postgres.id
  route_table_id = azurerm_route_table.data.id
}