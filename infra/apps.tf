resource "azurerm_container_app_environment" "main" {
  name                     = "cae-microservices"
  location                 = azurerm_resource_group.main.location
  resource_group_name      = azurerm_resource_group.main.name
  infrastructure_subnet_id = azurerm_subnet.apps.id

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

# The gateway calls the services by these names (see ApiGateway/ocelot.json).
resource "azurerm_container_app" "service" {
  for_each = toset(["productservice-sql", "orderservice-sql"])

  name                         = each.key
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  secret {
    name  = "database"
    value = local.connection_string
  }

  ingress {
    external_enabled           = false
    allow_insecure_connections = true # the gateway speaks plain HTTP inside the environment
    target_port                = 80
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 0 # nothing runs, and nothing is billed, without traffic
    max_replicas = 2

    container {
      name   = "app"
      image  = "${var.image_prefix}/${each.key}:${var.image_tag}"
      cpu    = 0.25
      memory = "0.5Gi"

      env {
        name        = "ConnectionStrings__DefaultConnection"
        secret_name = "database"
      }
    }
  }
}

resource "azurerm_container_app" "gateway" {
  name                         = "apigateway"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  ingress {
    external_enabled = true
    target_port      = 80
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 0
    max_replicas = 2

    container {
      name   = "app"
      image  = "${var.image_prefix}/apigateway:${var.image_tag}"
      cpu    = 0.25
      memory = "0.5Gi"
    }
  }
}
