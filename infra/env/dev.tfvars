# DEV - where we test. Same IP ranges as before; names end in -dev.
environment         = "dev"
resource_group_name = "rg-landing-zone-dev"
hub_address_space   = "10.0.0.0/16"
app_address_space   = "10.1.0.0/16"
data_address_space  = "10.2.0.0/16"
enable_lock         = false
