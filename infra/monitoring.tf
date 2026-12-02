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


resource "azurerm_application_insights" "main" {
  name                = "appi-jobportal"
  location            = azurerm_resource_group.lz.location
  resource_group_name = azurerm_resource_group.lz.name
  workspace_id        = azurerm_log_analytics_workspace.main.id
  application_type    = "web"
  tags                = local.common_tags
}

resource "azurerm_application_insights_standard_web_test" "home" {
  name                    = "webtest-jobportal-home"
  location                = azurerm_resource_group.lz.location
  resource_group_name     = azurerm_resource_group.lz.name
  application_insights_id = azurerm_application_insights.main.id
  geo_locations           = ["us-va-ash-azr", "us-il-ch1-azr", "us-ca-sjc-azr"]
  frequency               = 300
  timeout                 = 30
  enabled                 = true

  request {
    url = "https://${azurerm_public_ip.web.fqdn}"
  }

  validation_rules {
    expected_status_code = 200
    ssl_check_enabled    = true
  }

  tags = merge(local.common_tags, {
    "hidden-link:${azurerm_application_insights.main.id}" = "Resource"
  })
}

resource "azurerm_monitor_metric_alert" "site_down" {
  name                = "alert-site-down"
  resource_group_name = azurerm_resource_group.lz.name
  scopes = [
    azurerm_application_insights_standard_web_test.home.id,
    azurerm_application_insights.main.id
  ]
  description = "Job portal failed the availability test from 2 or more locations"
  severity    = 1
  frequency   = "PT1M"
  window_size = "PT5M"

  application_insights_web_test_location_availability_criteria {
    web_test_id           = azurerm_application_insights_standard_web_test.home.id
    component_id          = azurerm_application_insights.main.id
    failed_location_count = 2
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = local.common_tags
}

resource "azurerm_monitor_diagnostic_setting" "postgres" {
  name                       = "diag-postgres"
  target_resource_id         = azurerm_postgresql_flexible_server.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "PostgreSQLLogs"
  }
}