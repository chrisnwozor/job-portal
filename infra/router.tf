# ROUTER NIC
resource "azurerm_network_interface" "router" {
  name                  = "nic-vm-router"
  location              = azurerm_resource_group.lz.location
  resource_group_name   = azurerm_resource_group.lz.name
  ip_forwarding_enabled = true

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = module.network.subnet_shared_id
    private_ip_address_allocation = "Static"
    private_ip_address            = module.network.router_ip
  }

  tags = local.common_tags
}

# ROUTER VM
resource "azurerm_linux_virtual_machine" "router" {
  name                            = "vm-router"
  location                        = azurerm_resource_group.lz.location
  resource_group_name             = azurerm_resource_group.lz.name
  size                            = "Standard_B2ts_v2"
  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.router.id]

  custom_data = base64encode(templatefile("${path.module}/router-init.yaml", {
    web_prefix      = module.network.web_prefix
    api_prefix      = module.network.api_prefix
    appsvc_prefix   = module.network.appsvc_prefix
    db_prefix       = module.network.db_prefix
    postgres_prefix = module.network.postgres_prefix
  }))

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  boot_diagnostics {}

  tags = local.common_tags
}

# AUTO-SHUTDOWN 11 PM
resource "azurerm_dev_test_global_vm_shutdown_schedule" "router" {
  virtual_machine_id    = azurerm_linux_virtual_machine.router.id
  location              = azurerm_resource_group.lz.location
  enabled               = true
  daily_recurrence_time = "2300"
  timezone              = "Eastern Standard Time"

  notification_settings {
    enabled = false
  }

  tags = local.common_tags
}

#NIC API
resource "azurerm_network_interface" "api" {
  name                = "nic-vm-api"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name


  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = module.network.subnet_api_id
    private_ip_address_allocation = "Dynamic"

  }

  tags = local.common_tags
}

# API VM
resource "azurerm_linux_virtual_machine" "api" {
  name                            = "vm-api"
  location                        = azurerm_resource_group.lz.location
  resource_group_name             = azurerm_resource_group.lz.name
  size                            = "Standard_B2ts_v2"
  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.api.id]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  boot_diagnostics {}

  tags = local.common_tags
}

# AUTO-SHUTDOWN 11 PM
resource "azurerm_dev_test_global_vm_shutdown_schedule" "api" {
  virtual_machine_id    = azurerm_linux_virtual_machine.api.id
  location              = azurerm_resource_group.lz.location
  enabled               = true
  daily_recurrence_time = "2300"
  timezone              = "Eastern Standard Time"

  notification_settings {
    enabled = false
  }

  tags = local.common_tags
}
