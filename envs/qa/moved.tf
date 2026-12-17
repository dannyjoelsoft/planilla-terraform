# Migración de recursos raíz hacia module.env sin destruir infraestructura existente.
# Se puede eliminar este archivo después de aplicar `terraform apply` en este ambiente.

moved {
  from = azurerm_user_assigned_identity.uai_01
  to   = module.env.azurerm_user_assigned_identity.uai_01
}

moved {
  from = azurerm_role_assignment.acr_pull
  to   = module.env.azurerm_role_assignment.acr_pull
}

moved {
  from = azurerm_virtual_network.vnet_01
  to   = module.env.azurerm_virtual_network.vnet_01
}

moved {
  from = module.env.azurerm_virtual_network.vnet_01
  to   = module.env.azurerm_virtual_network.vnet_01[0]
}

moved {
  from = azurerm_subnet.snet_cae
  to   = module.env.azurerm_subnet.snet_cae
}

moved {
  from = module.env.azurerm_subnet.snet_cae
  to   = module.env.azurerm_subnet.snet_cae[0]
}

moved {
  from = azurerm_subnet.snet_pe
  to   = module.env.azurerm_subnet.snet_pe
}

moved {
  from = module.env.azurerm_subnet.snet_pe
  to   = module.env.azurerm_subnet.snet_pe[0]
}

moved {
  from = azurerm_private_dns_zone.dns_sql
  to   = module.env.azurerm_private_dns_zone.dns_sql
}

moved {
  from = module.env.azurerm_private_dns_zone.dns_sql
  to   = module.env.azurerm_private_dns_zone.dns_sql[0]
}

moved {
  from = azurerm_private_dns_zone_virtual_network_link.dns_sql_link
  to   = module.env.azurerm_private_dns_zone_virtual_network_link.dns_sql_link
}

moved {
  from = module.env.azurerm_private_dns_zone_virtual_network_link.dns_sql_link
  to   = module.env.azurerm_private_dns_zone_virtual_network_link.dns_sql_link[0]
}

moved {
  from = azurerm_private_endpoint.pe_sql
  to   = module.env.azurerm_private_endpoint.pe_sql
}

moved {
  from = azurerm_private_dns_zone.dns_kv
  to   = module.env.azurerm_private_dns_zone.dns_kv
}

moved {
  from = module.env.azurerm_private_dns_zone.dns_kv
  to   = module.env.azurerm_private_dns_zone.dns_kv[0]
}

moved {
  from = azurerm_private_dns_zone_virtual_network_link.dns_kv_link
  to   = module.env.azurerm_private_dns_zone_virtual_network_link.dns_kv_link
}

moved {
  from = module.env.azurerm_private_dns_zone_virtual_network_link.dns_kv_link
  to   = module.env.azurerm_private_dns_zone_virtual_network_link.dns_kv_link[0]
}

moved {
  from = azurerm_private_endpoint.pe_kv
  to   = module.env.azurerm_private_endpoint.pe_kv
}

moved {
  from = random_password.sql_admin_password
  to   = module.env.random_password.sql_admin_password
}

moved {
  from = azurerm_mssql_server.sql_01
  to   = module.env.azurerm_mssql_server.sql_01
}

moved {
  from = azurerm_mssql_firewall_rule.sqlfr_01
  to   = module.env.azurerm_mssql_firewall_rule.sqlfr_01
}

moved {
  from = azurerm_mssql_database.sqldb_01
  to   = module.env.azurerm_mssql_database.sqldb_01
}

moved {
  from = random_string.st_suffix
  to   = module.env.random_string.st_suffix
}

moved {
  from = azurerm_storage_account.sa_storage
  to   = module.env.azurerm_storage_account.sa_storage
}

moved {
  from = azurerm_storage_share.storage
  to   = module.env.azurerm_storage_share.storage
}

moved {
  from = azurerm_container_app_environment_storage.files
  to   = module.env.azurerm_container_app_environment_storage.files
}

moved {
  from = random_string.kv_suffix
  to   = module.env.random_string.kv_suffix
}

moved {
  from = random_password.jwt_access_secret
  to   = module.env.random_password.jwt_access_secret
}

moved {
  from = random_password.jwt_refresh_secret
  to   = module.env.random_password.jwt_refresh_secret
}

moved {
  from = random_password.admin_password
  to   = module.env.random_password.admin_password
}

moved {
  from = azurerm_key_vault.kv_01
  to   = module.env.azurerm_key_vault.kv_01
}

moved {
  from = azurerm_role_assignment.kv_deployer_officer
  to   = module.env.azurerm_role_assignment.kv_deployer_officer
}

moved {
  from = azurerm_role_assignment.kv_uai_secrets_user
  to   = module.env.azurerm_role_assignment.kv_uai_secrets_user
}

moved {
  from = azurerm_key_vault_secret.sql_admin_password
  to   = module.env.azurerm_key_vault_secret.sql_admin_password
}

moved {
  from = azurerm_key_vault_secret.database_url
  to   = module.env.azurerm_key_vault_secret.database_url
}

moved {
  from = azurerm_key_vault_secret.jwt_access_secret
  to   = module.env.azurerm_key_vault_secret.jwt_access_secret
}

moved {
  from = azurerm_key_vault_secret.jwt_refresh_secret
  to   = module.env.azurerm_key_vault_secret.jwt_refresh_secret
}

moved {
  from = azurerm_key_vault_secret.admin_password
  to   = module.env.azurerm_key_vault_secret.admin_password
}

moved {
  from = azurerm_log_analytics_workspace.law_01
  to   = module.env.azurerm_log_analytics_workspace.law_01
}

moved {
  from = module.env.azurerm_log_analytics_workspace.law_01
  to   = module.env.azurerm_log_analytics_workspace.law_01[0]
}

moved {
  from = azurerm_container_app_environment.cae_01
  to   = module.env.azurerm_container_app_environment.cae_01
}

moved {
  from = module.env.azurerm_container_app_environment.cae_01
  to   = module.env.azurerm_container_app_environment.cae_01[0]
}

moved {
  from = azurerm_container_app.ca_api
  to   = module.env.azurerm_container_app.ca_api
}

moved {
  from = azurerm_container_app.ca_web
  to   = module.env.azurerm_container_app.ca_web
}
