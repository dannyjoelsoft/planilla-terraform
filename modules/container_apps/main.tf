resource "azurerm_log_analytics_workspace" "law_01" {
  name                = "log-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

resource "azurerm_user_assigned_identity" "uai_01" {
  name                = "uai-${var.name_prefix}-apps"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.uai_01.principal_id
}

resource "azurerm_role_assignment" "kv_secrets_user" {
  scope                = var.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.uai_01.principal_id
}

resource "azurerm_container_app_environment" "cae_01" {
  name                       = "cae-${var.name_prefix}"
  resource_group_name        = var.resource_group_name
  location                   = var.location
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law_01.id
  infrastructure_subnet_id   = var.subnet_id
  tags                       = var.tags

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  lifecycle {
    # Azure crea este RG administrado automáticamente.
    ignore_changes = [infrastructure_resource_group_name]
  }
}

resource "azurerm_container_app_environment_storage" "caes_01" {
  name                         = "storage"
  container_app_environment_id = azurerm_container_app_environment.cae_01.id
  account_name                 = var.storage_account_name
  share_name                   = var.storage_share_name
  access_key                   = var.storage_access_key
  access_mode                  = "ReadWrite"
}

# ---------------------------------------------------------------- Frontend
resource "azurerm_container_app" "ca_web" {
  name                         = "planilla-web"
  container_app_environment_id = azurerm_container_app_environment.cae_01.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = var.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.uai_01.id]
  }

  registry {
    server   = var.acr_login_server
    identity = azurerm_user_assigned_identity.uai_01.id
  }

  ingress {
    external_enabled = true
    target_port      = 3000
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = var.web_min_replicas
    max_replicas = var.web_max_replicas

    container {
      name   = "web"
      image  = "${var.acr_login_server}/planilla-web:${var.web_image_tag}"
      cpu    = 0.5
      memory = "1Gi"
    }
  }

  depends_on = [azurerm_role_assignment.acr_pull]
}

# --------------------------------------------------------------------- API
resource "azurerm_container_app" "ca_api" {
  # El frontend construye su imagen con API_URL=http://planilla-api: no cambiar el nombre.
  name                         = "planilla-api"
  container_app_environment_id = azurerm_container_app_environment.cae_01.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"
  tags                         = var.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.uai_01.id]
  }

  registry {
    server   = var.acr_login_server
    identity = azurerm_user_assigned_identity.uai_01.id
  }

  dynamic "secret" {
    for_each = var.secret_ids
    content {
      name                = lower(secret.key)
      key_vault_secret_id = secret.value
      identity            = azurerm_user_assigned_identity.uai_01.id
    }
  }

  ingress {
    external_enabled = false
    target_port      = 3001
    transport        = "http"
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = var.api_min_replicas
    max_replicas = var.api_max_replicas

    container {
      name   = "api"
      image  = "${var.acr_login_server}/planilla-api:${var.api_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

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
        value = "https://${azurerm_container_app.ca_web.ingress[0].fqdn}"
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

      # El entrypoint aplica migraciones antes de escuchar: margen de arranque.
      liveness_probe {
        transport               = "HTTP"
        port                    = 3001
        path                    = "/api/health"
        initial_delay           = 30
        failure_count_threshold = 10
      }
    }

    volume {
      name         = "storage"
      storage_type = "AzureFile"
      storage_name = azurerm_container_app_environment_storage.caes_01.name
    }
  }

  depends_on = [
    azurerm_role_assignment.acr_pull,
    azurerm_role_assignment.kv_secrets_user,
  ]
}
