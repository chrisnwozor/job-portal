module "network" {
  source = "./modules/network"

  resource_group_name = azurerm_resource_group.lz.name
  location            = azurerm_resource_group.lz.location
  environment         = var.environment
  hub_address_space   = var.hub_address_space
  app_address_space   = var.app_address_space
  data_address_space  = var.data_address_space
  tags                = local.common_tags
}