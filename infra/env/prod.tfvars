# PROD - where customers would be. Different RG, IP ranges and names.
environment         = "prod"
resource_group_name = "rg-landing-zone-prod"
hub_address_space   = "10.100.0.0/16"
app_address_space   = "10.101.0.0/16"
data_address_space  = "10.102.0.0/16"
enable_lock         = true
