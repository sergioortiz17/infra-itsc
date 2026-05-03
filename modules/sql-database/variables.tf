variable "location" {
  description = "Azure region"
  type        = string
}

variable "resource_group_name" {
  description = "Nombre del resource group"
  type        = string
}

variable "server_name" {
  description = "Nombre del SQL Server"
  type        = string
}

variable "database_name" {
  description = "Nombre de la base de datos"
  type        = string
}

variable "admin_username" {
  description = "Usuario administrador del SQL Server"
  type        = string
  sensitive   = true
}

variable "admin_password" {
  description = "Contraseña del administrador"
  type        = string
  sensitive   = true
}

variable "max_size_gb" {
  description = "Tamaño máximo de la DB en GB (máx 32 en tier gratuito)"
  type        = number
  default     = 32
}

variable "allowed_ips" {
  description = "Mapa de nombre -> IP para las reglas de firewall del equipo"
  type        = map(string)
  default     = {}
  # Ejemplo:
  # {
  #   "nombre-apellido" = "x.x.x.x"
  #   "compañero-1" = "200.x.x.x"
  # }
}

variable "allow_azure_services" {
  description = "Habilita la regla AllowAzureServices (0.0.0.0→0.0.0.0). Permite cualquier servicio Azure, incluso de otros tenants."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags comunes"
  type        = map(string)
  default     = {}
}
