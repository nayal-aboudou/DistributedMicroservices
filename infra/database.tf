resource "random_password" "database" {
  length  = 32
  special = false # no character to escape in the connection string
}

# No public address: only the virtual network can reach this server.
resource "azurerm_postgresql_flexible_server" "main" {
  name                          = "psql-microservices-${random_string.suffix.result}"
  location                      = azurerm_resource_group.main.location
  resource_group_name           = azurerm_resource_group.main.name
  version                       = "16"
  sku_name                      = "B_Standard_B1ms"
  storage_mb                    = 32768
  zone                          = "2" # zone 1 had no capacity left
  administrator_login           = "ms_admin"
  administrator_password        = random_password.database.result
  delegated_subnet_id           = azurerm_subnet.database.id
  private_dns_zone_id           = azurerm_private_dns_zone.database.id
  public_network_access_enabled = false

  depends_on = [azurerm_private_dns_zone_virtual_network_link.database]
}

resource "azurerm_postgresql_flexible_server_database" "main" {
  name      = "microservices_db"
  server_id = azurerm_postgresql_flexible_server.main.id
}

locals {
  connection_string = join(";", [
    "Host=${azurerm_postgresql_flexible_server.main.fqdn}",
    "Database=${azurerm_postgresql_flexible_server_database.main.name}",
    "Username=${azurerm_postgresql_flexible_server.main.administrator_login}",
    "Password=${random_password.database.result}",
    "SSL Mode=VerifyFull",
  ])
}
