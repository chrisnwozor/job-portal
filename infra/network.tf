resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name
  address_space       = ["10.0.0.0/16"]
  tags                = local.common_tags
}

resource "azurerm_subnet" "shared" {
  name                            = "snet-shared"
  resource_group_name             = azurerm_resource_group.lz.name
  virtual_network_name            = azurerm_virtual_network.hub.name
  address_prefixes                = ["10.0.1.0/24"]
  default_outbound_access_enabled = false

}

//VNET APP
resource "azurerm_virtual_network" "app" {
  name                = "vnet-app"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name
  address_space       = ["10.1.0.0/16"]
  tags                = local.common_tags
}

//SNET WEB
resource "azurerm_subnet" "web" {
  name                            = "snet-web"
  resource_group_name             = azurerm_resource_group.lz.name
  virtual_network_name            = azurerm_virtual_network.app.name
  address_prefixes                = ["10.1.1.0/24"]
  default_outbound_access_enabled = false

}

//SNET API
resource "azurerm_subnet" "api" {
  name                            = "snet-api"
  resource_group_name             = azurerm_resource_group.lz.name
  virtual_network_name            = azurerm_virtual_network.app.name
  address_prefixes                = ["10.1.2.0/24"]
  default_outbound_access_enabled = false

}

//VNET DATA
resource "azurerm_virtual_network" "data" {
  name                = "vnet-data"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name
  address_space       = ["10.2.0.0/16"]
  tags                = local.common_tags
}

//SNET DB
resource "azurerm_subnet" "db" {
  name                            = "snet-db"
  resource_group_name             = azurerm_resource_group.lz.name
  virtual_network_name            = azurerm_virtual_network.data.name
  address_prefixes                = ["10.2.1.0/24"]
  default_outbound_access_enabled = false

}

# HUB -> APP
resource "azurerm_virtual_network_peering" "hub_to_app" {
  name                      = "peer-hub-to-app"
  resource_group_name       = azurerm_resource_group.lz.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.app.id
  depends_on                = [azurerm_subnet.web, azurerm_subnet.api, azurerm_subnet.appsvc]
}

# APP -> HUB
resource "azurerm_virtual_network_peering" "app_to_hub" {
  name                      = "peer-app-to-hub"
  resource_group_name       = azurerm_resource_group.lz.name
  virtual_network_name      = azurerm_virtual_network.app.name
  remote_virtual_network_id = azurerm_virtual_network.hub.id
  allow_forwarded_traffic   = true
  depends_on                = [azurerm_subnet.web, azurerm_subnet.api, azurerm_subnet.appsvc]
}

//Hub to data
resource "azurerm_virtual_network_peering" "hub_to_data" {
  name                      = "peer-hub-to-data"
  resource_group_name       = azurerm_resource_group.lz.name
  virtual_network_name      = azurerm_virtual_network.hub.name
  remote_virtual_network_id = azurerm_virtual_network.data.id
  depends_on                = [azurerm_subnet.db, azurerm_subnet.postgres]
}

//data to hub
resource "azurerm_virtual_network_peering" "data_to_hub" {
  name                      = "peer-data-to-hub"
  resource_group_name       = azurerm_resource_group.lz.name
  virtual_network_name      = azurerm_virtual_network.data.name
  remote_virtual_network_id = azurerm_virtual_network.hub.id
  allow_forwarded_traffic   = true
  depends_on                = [azurerm_subnet.db, azurerm_subnet.postgres]

}


# SNET APP SERVICE (outbound from the website)
resource "azurerm_subnet" "appsvc" {
  name                            = "snet-appsvc"
  resource_group_name             = azurerm_resource_group.lz.name
  virtual_network_name            = azurerm_virtual_network.app.name
  address_prefixes                = ["10.1.3.0/24"]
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
  resource_group_name             = azurerm_resource_group.lz.name
  virtual_network_name            = azurerm_virtual_network.data.name
  address_prefixes                = ["10.2.2.0/24"]
  default_outbound_access_enabled = false

  delegation {
    name = "postgres"
    service_delegation {
      name    = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }
}