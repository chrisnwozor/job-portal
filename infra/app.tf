# # THE COMPUTER (App Service plan)
# resource "azurerm_service_plan" "app" {
#   name                = "asp-jobportal"
#   location            = azurerm_resource_group.lz.location
#   resource_group_name = azurerm_resource_group.lz.name
#   os_type             = "Linux"
#   sku_name            = "B1"
#   tags                = local.common_tags
# }

# # THE WEBSITE (Web App)
# resource "azurerm_linux_web_app" "app" {
#   name                      = "app-jobportal-cn"
#   location                  = azurerm_resource_group.lz.location
#   resource_group_name       = azurerm_resource_group.lz.name
#   service_plan_id           = azurerm_service_plan.app.id
#   virtual_network_subnet_id = module.network.subnet_appsvc_id
#   https_only                = true

#   identity {
#     type = "SystemAssigned"
#   }

#   site_config {
#     vnet_route_all_enabled = false
#     application_stack {
#       node_version = "20-lts"
#     }
#   }

#   app_settings = {
#     WEBSITE_DNS_SERVER = "168.63.129.16"
#   }

#   tags = local.common_tags
# }