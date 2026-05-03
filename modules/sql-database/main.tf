resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_mssql_server" "this" {
  name                         = var.server_name
  resource_group_name          = azurerm_resource_group.this.name
  location                     = azurerm_resource_group.this.location
  version                      = "12.0"
  administrator_login          = var.admin_username
  administrator_login_password = var.admin_password

  tags = var.tags

  lifecycle {
    # azuread_administrator: configurado fuera de Terraform, ignorar para no eliminarlo
    ignore_changes = [azuread_administrator]
  }
}

resource "azurerm_mssql_database" "this" {
  name         = var.database_name
  server_id    = azurerm_mssql_server.this.id
  collation   = "SQL_Latin1_General_CP1_CI_AS"
  max_size_gb = var.max_size_gb
  sku_name     = "GP_S_Gen5_1"  # General Purpose Serverless Gen5 1 vCore

  # -1 = Azure aplica el minimo del tier gratuito (60 min)
  auto_pause_delay_in_minutes = -1

  min_capacity = 0.5

  storage_account_type = "Local"

  tags = var.tags

  lifecycle {
    prevent_destroy = true
    # auto_pause_delay_in_minutes: Azure siempre devuelve 60 en el tier gratuito aunque se envie -1
    # azuread_administrator: gestionado fuera de Terraform, no tocar
    ignore_changes = [auto_pause_delay_in_minutes, storage_account_type]
  }
}


# Permite conexiones desde servicios Azure (incluye otros tenants — comportamiento estándar de Azure)
resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  count = var.allow_azure_services ? 1 : 0

  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# Firewall: IPs del equipo
resource "azurerm_mssql_firewall_rule" "team_ips" {
  for_each = var.allowed_ips

  name             = each.key
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = each.value
  end_ip_address   = each.value
}
