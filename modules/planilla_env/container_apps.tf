resource "azurerm_log_analytics_workspace" "law_01" {
  count               = local.create_shared_infra ? 1 : 0
  name                = "law-${var.project_name}-${var.location}-${var.environment}"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

data "azurerm_log_analytics_workspace" "law_shared" {
  count               = local.create_shared_infra ? 0 : 1
  name                = "law-${var.project_name}-${var.location}-${var.shared_environment_name}"
  resource_group_name = data.azurerm_resource_group.main.name
}

resource "azurerm_container_app_environment" "cae_01" {
  count                      = local.create_shared_infra ? 1 : 0
  name                       = "cae-${var.project_name}-${var.location}-${var.environment}"
  location                   = data.azurerm_resource_group.main.location
  resource_group_name        = data.azurerm_resource_group.main.name
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law_01[0].id
  infrastructure_subnet_id   = azurerm_subnet.snet_cae[0].id
  tags                       = local.tags

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  lifecycle {
    ignore_changes = [infrastructure_resource_group_name]
  }
}

data "azurerm_container_app_environment" "cae_shared" {
  count               = local.create_shared_infra ? 0 : 1
  name                = "cae-${var.project_name}-${var.location}-${var.shared_environment_name}"
  resource_group_name = data.azurerm_resource_group.main.name

  lifecycle {
    precondition {
      condition     = var.shared_environment_name != var.environment
      error_message = "shared_environment_name no puede ser igual al entorno actual."
    }
  }
}

resource "azurerm_container_app" "ca_api" {
  name                         = local.api_app_name
  container_app_environment_id = local.cae_id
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
    name                = "database-url"
    key_vault_secret_id = azurerm_key_vault_secret.database_url.versionless_id
    identity            = azurerm_user_assigned_identity.uai_01.id
  }

  secret {
    name                = "jwt-access-secret"
    key_vault_secret_id = azurerm_key_vault_secret.jwt_access_secret.versionless_id
    identity            = azurerm_user_assigned_identity.uai_01.id
  }

  secret {
    name                = "jwt-refresh-secret"
    key_vault_secret_id = azurerm_key_vault_secret.jwt_refresh_secret.versionless_id
    identity            = azurerm_user_assigned_identity.uai_01.id
  }

  secret {
    name                = "admin-password"
    key_vault_secret_id = azurerm_key_vault_secret.admin_password.versionless_id
    identity            = azurerm_user_assigned_identity.uai_01.id
  }

  template {
    min_replicas = var.api_min_replicas
    max_replicas = var.api_max_replicas

    container {
      name   = "planillaapi"
      image  = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
      cpu    = var.api_cpu
      memory = var.api_memory

      env {
        name        = "DATABASE_URL"
        secret_name = "database-url"
      }

      env {
        name        = "JWT_ACCESS_SECRET"
        secret_name = "jwt-access-secret"
      }

      env {
        name        = "JWT_REFRESH_SECRET"
        secret_name = "jwt-refresh-secret"
      }

      env {
        name        = "ADMIN_PASSWORD"
        secret_name = "admin-password"
      }

      env {
        name  = "ADMIN_EMAIL"
        value = var.admin_email
      }

      env {
        name  = "STORAGE_ROOT"
        value = "/data/storage"
      }

      env {
        name  = "CORS_ORIGIN"
        value = local.web_app_url
      }

      env {
        name  = "COOKIE_SECURE"
        value = "true"
      }

      env {
        name  = "PORT"
        value = "3001"
      }

      volume_mounts {
        name = "storage"
        path = "/data/storage"
      }

      liveness_probe {
        transport               = "HTTP"
        port                    = 3001
        path                    = "/api/v1/health"
        initial_delay           = 30
        interval_seconds        = 30
        timeout                 = 5
        failure_count_threshold = 10
      }

      readiness_probe {
        transport               = "HTTP"
        port                    = 3001
        path                    = "/api/v1/health"
        interval_seconds        = 15
        timeout                 = 5
        failure_count_threshold = 5
      }
    }

    volume {
      name         = "storage"
      storage_type = "AzureFile"
      storage_name = azurerm_container_app_environment_storage.files.name
    }
  }

  ingress {
    external_enabled           = false
    target_port                = 3001
    transport                  = "http"
    allow_insecure_connections = true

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
    azurerm_key_vault_secret.database_url,
    azurerm_key_vault_secret.jwt_access_secret,
    azurerm_key_vault_secret.jwt_refresh_secret,
    azurerm_key_vault_secret.admin_password,
    azurerm_container_app_environment_storage.files,
    azurerm_private_endpoint.pe_kv,
    azurerm_private_dns_zone_virtual_network_link.dns_kv_link,
    azurerm_private_endpoint.pe_sql,
    azurerm_private_dns_zone_virtual_network_link.dns_sql_link,
  ]
}

resource "azurerm_container_app" "ca_web" {
  name                         = local.web_app_name
  container_app_environment_id = local.cae_id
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
      name   = "planillaweb"
      image  = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
      cpu    = var.web_cpu
      memory = var.web_memory

      env {
        name  = "API_URL"
        value = local.api_internal_url
      }

      liveness_probe {
        transport               = "HTTP"
        port                    = 3000
        path                    = "/login"
        initial_delay           = 10
        interval_seconds        = 30
        timeout                 = 5
        failure_count_threshold = 3
      }

      readiness_probe {
        transport               = "HTTP"
        port                    = 3000
        path                    = "/login"
        interval_seconds        = 15
        timeout                 = 5
        failure_count_threshold = 3
      }
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 3000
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
    azurerm_container_app.ca_api,
  ]
}
