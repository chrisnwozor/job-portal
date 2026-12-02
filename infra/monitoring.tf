resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-jobportal"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = local.common_tags
}

# PART 3: THE INSTRUCTIONS (what to collect, where to send it)
resource "azurerm_monitor_data_collection_rule" "linux" {
  name                = "dcr-linux"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name

  destinations {
    log_analytics {
      workspace_resource_id = azurerm_log_analytics_workspace.main.id
      name                  = "logs"
    }
  }

  data_flow {
    streams      = ["Microsoft-Perf", "Microsoft-Syslog"]
    destinations = ["logs"]
  }

  data_sources {
    performance_counter {
      name                          = "perf"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "\\Processor(*)\\% Processor Time",
        "\\Memory(*)\\% Used Memory",
        "\\Logical Disk(*)\\% Free Space",
      ]
    }

    syslog {
      name           = "syslog"
      streams        = ["Microsoft-Syslog"]
      facility_names = ["*"]
      log_levels     = ["Warning", "Error", "Critical", "Alert", "Emergency"]
    }
  }

  tags = local.common_tags
}

# PART 2: THE MAIL CARRIER (agent on vm-web)
resource "azurerm_virtual_machine_extension" "ama_web" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.web.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  automatic_upgrade_enabled  = true
  tags                       = local.common_tags
}

# LINK THE INSTRUCTIONS TO vm-web
resource "azurerm_monitor_data_collection_rule_association" "web" {
  name                    = "dcra-web"
  target_resource_id      = azurerm_linux_virtual_machine.web.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.linux.id
}

resource "azurerm_monitor_action_group" "main" {
  name                = "ag-jobportal"
  resource_group_name = azurerm_resource_group.lz.name
  short_name          = "jobportal"

  email_receiver {
    name          = "email-chris"
    email_address = var.letsencrypt_email
  }

  tags = local.common_tags
}

resource "azurerm_monitor_metric_alert" "cpu_web" {
  name                = "alert-cpu-vm-web"
  resource_group_name = azurerm_resource_group.lz.name
  scopes              = [azurerm_linux_virtual_machine.web.id]
  description         = "CPU on vm-web is above 80% for 5 minutes"
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }
  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = local.common_tags
}