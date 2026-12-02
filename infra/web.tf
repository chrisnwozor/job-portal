# PUBLIC IP
resource "azurerm_public_ip" "web" {
  name                = "pip-vm-web"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "jobportal-cn${local.name_suffix}"
  tags                = local.common_tags
}

# NIC
resource "azurerm_network_interface" "web" {
  name                = "nic-vm-web"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = module.network.subnet_web_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.web.id
  }

  tags = local.common_tags
}

# VM
resource "azurerm_linux_virtual_machine" "web" {
  name                            = "vm-web"
  location                        = azurerm_resource_group.lz.location
  resource_group_name             = azurerm_resource_group.lz.name
  size                            = "Standard_B2ts_v2"
  admin_username                  = var.admin_username
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.web.id]

  custom_data = base64encode(templatefile("${path.module}/web-init.yaml", {
    kv_name    = azurerm_key_vault.main.name
    db_host    = azurerm_postgresql_flexible_server.main.fqdn
    site_host  = azurerm_public_ip.web.fqdn
    le_email   = var.letsencrypt_email
    le_staging = var.letsencrypt_staging
  }))

  depends_on = [
    azurerm_postgresql_flexible_server_configuration.extensions,
    azurerm_linux_virtual_machine.router,
    azurerm_key_vault_secret.db_password
  ]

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

  identity {
    type = "SystemAssigned"
  }
}

# AUTO-SHUTDOWN
resource "azurerm_dev_test_global_vm_shutdown_schedule" "web" {
  virtual_machine_id    = azurerm_linux_virtual_machine.web.id
  location              = azurerm_resource_group.lz.location
  enabled               = true
  daily_recurrence_time = "2300"
  timezone              = "Eastern Standard Time"

  notification_settings {
    enabled = false
  }

  tags = local.common_tags
}

# PRINT THE WEBSITE ADDRESS
output "web_url" {
  value = "https://${azurerm_public_ip.web.fqdn}"
}