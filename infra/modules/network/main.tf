resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.hub_address_space]
  tags                = var.tags
}

resource "azurerm_subnet" "shared" {
  name                            = "snet-shared"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.hub.name
  address_prefixes                = [cidrsubnet(var.hub_address_space, 8, 1)]
  default_outbound_access_enabled = false

}

//VNET APP
resource "azurerm_virtual_network" "app" {
  name                = "vnet-app"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.app_address_space]
  tags                = var.tags
}

//SNET WEB
resource "azurerm_subnet" "web" {
  name                            = "snet-web"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.app.name
  address_prefixes                = [cidrsubnet(var.app_address_space, 8, 1)]
  default_outbound_access_enabled = false

}

//SNET API
resource "azurerm_subnet" "api" {
  name                            = "snet-api"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.app.name
  address_prefixes                = [cidrsubnet(var.app_address_space, 8, 2)]
  default_outbound_access_enabled = false

}

//VNET DATA
resource "azurerm_virtual_network" "data" {
  name                = "vnet-data"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.data_address_space]
  tags                = var.tags
}

//SNET DB
resource "azurerm_subnet" "db" {
  name                            = "snet-db"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.data.name
  address_prefixes                = [cidrsubnet(var.data_address_space, 8, 1)]
  default_outbound_access_enabled = false

}

# HUB -> APP
resource "azurerm_virtual_network_peering" "hub_to_app" {
  name                      = "peer-hub-to-app"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.app.id
  depends_on                = [azurerm_subnet.web, azurerm_subnet.api, azurerm_subnet.appsvc]
}

# APP -> HUB
resource "azurerm_virtual_network_peering" "app_to_hub" {
  name                      = "peer-app-to-hub"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.app.name
  remote_virtual_network_id = azurerm_virtual_network.hub.id
  allow_forwarded_traffic   = true
  depends_on                = [azurerm_subnet.web, azurerm_subnet.api, azurerm_subnet.appsvc]
}

//Hub to data
resource "azurerm_virtual_network_peering" "hub_to_data" {
  name                      = "peer-hub-to-data"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.data.id
  depends_on                = [azurerm_subnet.db, azurerm_subnet.postgres]
}

//data to hub
resource "azurerm_virtual_network_peering" "data_to_hub" {
  name                      = "peer-data-to-hub"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.data.name
  remote_virtual_network_id = azurerm_virtual_network.hub.id
  allow_forwarded_traffic   = true
  depends_on                = [azurerm_subnet.db, azurerm_subnet.postgres]

}


# SNET APP SERVICE (outbound from the website)
resource "azurerm_subnet" "appsvc" {
  name                            = "snet-appsvc"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.app.name
  address_prefixes                = [cidrsubnet(var.app_address_space, 8, 3)]
  default_outbound_access_enabled = false

  delegation {
    name = "appsvc"
    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }

}

# SNET POSTGRES (the database)
resource "azurerm_subnet" "postgres" {
  name                            = "snet-postgres"
  resource_group_name             = var.resource_group_name
  virtual_network_name            = azurerm_virtual_network.data.name
  address_prefixes                = [cidrsubnet(var.data_address_space, 8, 2)]
  default_outbound_access_enabled = false

  delegation {
    name = "postgres"
    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}