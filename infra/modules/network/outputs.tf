output "vnet_hub_id" {
  value = azurerm_virtual_network.hub.id
}

output "vnet_app_id" {
  value = azurerm_virtual_network.app.id
}

output "vnet_data_id" {
  value = azurerm_virtual_network.data.id
}

output "subnet_shared_id" {
  value = azurerm_subnet.shared.id
}

output "subnet_web_id" {
  value = azurerm_subnet.web.id
}

output "subnet_api_id" {
  value = azurerm_subnet.api.id
}

output "subnet_appsvc_id" {
  value = azurerm_subnet.appsvc.id
}

output "subnet_db_id" {
  value = azurerm_subnet.db.id
}

output "subnet_postgres_id" {
  value = azurerm_subnet.postgres.id
}
# IP RANGES (so other files never hard-code addresses)
output "app_address_space" {
  value = var.app_address_space
}

output "data_address_space" {
  value = var.data_address_space
}

output "web_prefix" {
  value = azurerm_subnet.web.address_prefixes[0]
}

output "api_prefix" {
  value = azurerm_subnet.api.address_prefixes[0]
}

output "appsvc_prefix" {
  value = azurerm_subnet.appsvc.address_prefixes[0]
}

output "db_prefix" {
  value = azurerm_subnet.db.address_prefixes[0]
}

output "postgres_prefix" {
  value = azurerm_subnet.postgres.address_prefixes[0]
}

# Router always gets the 4th address of the shared subnet (10.0.1.4 in dev)
output "router_ip" {
  value = cidrhost(azurerm_subnet.shared.address_prefixes[0], 4)
}
