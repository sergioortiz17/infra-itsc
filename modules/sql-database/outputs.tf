output "server_fqdn" {
  description = "FQDN del SQL Server para conectarse desde DBeaver/app"
  value       = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "database_name" {
  description = "Nombre de la base de datos"
  value       = azurerm_mssql_database.this.name
}

output "server_name" {
  description = "Nombre del SQL Server"
  value       = azurerm_mssql_server.this.name
}

output "resource_group_name" {
  description = "Nombre del resource group"
  value       = azurerm_resource_group.this.name
}

output "connection_string" {
  description = "Connection string para EF Core"
  value       = "Server=tcp:${azurerm_mssql_server.this.fully_qualified_domain_name},1433;Database=${azurerm_mssql_database.this.name};User ID=${var.admin_username};Password=${var.admin_password};Encrypt=True;TrustServerCertificate=False;"
  sensitive   = true
}
