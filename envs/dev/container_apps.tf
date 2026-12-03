resource "azurerm_log_analytics_workspace" "law_01" {
  name                = "law-${var.project_name}-${var.location}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_container_app_environment" "aca_01" {
  name                       = "aca-${var.project_name}-${var.location}-${var.environment}"
  location                   = data.azurerm_resource_group.main.location
  resource_group_name        = data.azurerm_resource_group.main.name
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law_01.id
  infrastructure_subnet_id   = azurerm_subnet.snet_aca.id
  tags                       = local.tags

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  lifecycle {
    ignore_changes = [infrastructure_resource_group_name]
  }
}

resource "azurerm_container_app" "ca_api" {
  name                         = local.api_app_name
  container_app_environment_id = azurerm_container_app_environment.aca_01.id
  resource_group_name          = data.azurerm_resource_group.main.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.uai_01.id]
  }

  registry {
    server   = data.azurerm_container_registry.acr.login_server
    identity = azurerm_user_assigned_identity.uai_01.id
  }

  secret {
    name                = "sql-connection-string"
    key_vault_secret_id = azurerm_key_vault_secret.sql_connection_string.versionless_id
    identity            = azurerm_user_assigned_identity.uai_01.id
  }

  secret {
    name                = "jwt-secret-key"
    key_vault_secret_id = azurerm_key_vault_secret.jwt_secret_key.versionless_id
    identity            = azurerm_user_assigned_identity.uai_01.id
  }

  template {
    min_replicas = var.api_min_replicas
    max_replicas = var.api_max_replicas

    container {
      name   = "monolitomodular"
      image  = "${data.azurerm_container_registry.acr.login_server}/${var.api_image_name}"
      cpu    = var.api_cpu
      memory = var.api_memory

      env {
        name  = "ASPNETCORE_ENVIRONMENT"
        value = var.api_aspnetcore_environment
      }

      env {
        name  = "ASPNETCORE_HTTP_PORTS"
        value = "8080"
      }

      env {
        name  = "Database__AutoInitialize"
        value = tostring(var.database_auto_initialize)
      }

      env {
        name  = "Cors__AllowedOrigins__0"
        value = local.web_app_url
      }

      env {
        name  = "JwtSettings__Issuer"
        value = var.jwt_issuer
      }

      env {
        name  = "JwtSettings__Audience"
        value = var.jwt_audience
      }

      env {
        name        = "JwtSettings__SecretKey"
        secret_name = "jwt-secret-key"
      }

      env {
        name        = "ConnectionStrings__DefaultConnection"
        secret_name = "sql-connection-string"
      }

      liveness_probe {
        transport               = "HTTP"
        port                    = 8080
        path                    = "/api/v1/health"
        initial_delay           = 15
        interval_seconds        = 30
        timeout                 = 5
        failure_count_threshold = 3
      }

      readiness_probe {
        transport               = "HTTP"
        port                    = 8080
        path                    = "/api/v1/health"
        interval_seconds        = 30
        timeout                 = 5
        failure_count_threshold = 3
      }
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 8080
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].container[0].image
    ]
  }

  depends_on = [
    azurerm_role_assignment.acr_pull,
    azurerm_role_assignment.kv_uai_secrets_user,
    azurerm_key_vault_secret.sql_connection_string,
    azurerm_key_vault_secret.jwt_secret_key,
    azurerm_private_endpoint.pe_kv,
    azurerm_private_dns_zone_virtual_network_link.dns_kv_link,
    azurerm_private_endpoint.pe_sql,
    azurerm_private_dns_zone_virtual_network_link.dns_sql_link,
  ]
}

resource "azurerm_container_app" "ca_web" {
  name                         = local.web_app_name
  container_app_environment_id = azurerm_container_app_environment.aca_01.id
  resource_group_name          = data.azurerm_resource_group.main.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = local.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.uai_01.id]
  }

  registry {
    server   = data.azurerm_container_registry.acr.login_server
    identity = azurerm_user_assigned_identity.uai_01.id
  }

  template {
    min_replicas = var.web_min_replicas
    max_replicas = var.web_max_replicas

    container {
      name   = "marisys"
      image  = "${data.azurerm_container_registry.acr.login_server}/${var.web_image_name}"
      cpu    = var.web_cpu
      memory = var.web_memory

      env {
        name  = "VITE_API_BASE_URL"
        value = "${local.api_app_url}/api/v1"
      }

      env {
        name  = "VITE_ALLOWED_API_ORIGINS"
        value = local.api_app_url
      }

      liveness_probe {
        transport               = "HTTP"
        port                    = 8080
        path                    = "/health"
        initial_delay           = 5
        interval_seconds        = 30
        timeout                 = 5
        failure_count_threshold = 3
      }

      readiness_probe {
        transport               = "HTTP"
        port                    = 8080
        path                    = "/health"
        interval_seconds        = 30
        timeout                 = 5
        failure_count_threshold = 3
      }
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 8080
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].container[0].image
    ]
  }

  depends_on = [
    azurerm_role_assignment.acr_pull,
  ]
}
