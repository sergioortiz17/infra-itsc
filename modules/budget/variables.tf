variable "budget_name" {
  description = "Nombre del budget"
  type        = string
  default     = "budget-itsc-dev"
}

variable "amount" {
  description = "Monto máximo en USD"
  type        = number
  default     = 5
}

variable "start_date" {
  description = "Fecha de inicio del budget (primer día del mes actual, formato RFC3339)"
  type        = string
  # Ejemplo: "2026-05-01T00:00:00Z"
}

variable "alert_emails" {
  description = "Lista de emails que reciben alertas"
  type        = list(string)
}
