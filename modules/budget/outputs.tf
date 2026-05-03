output "budget_id" {
  description = "ID del budget creado"
  value       = azurerm_consumption_budget_subscription.this.id
}

output "budget_name" {
  description = "Nombre del budget"
  value       = azurerm_consumption_budget_subscription.this.name
}

output "budget_amount" {
  description = "Monto configurado en USD"
  value       = azurerm_consumption_budget_subscription.this.amount
}
