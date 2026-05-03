data "azurerm_subscription" "current" {}

resource "azurerm_consumption_budget_subscription" "this" {
  name            = var.budget_name
  subscription_id = data.azurerm_subscription.current.id

  amount     = var.amount
  time_grain = "Monthly"

  time_period {
    start_date = var.start_date  # formato: "2026-05-01T00:00:00Z"
  }

  # Alerta al 80% del budget
  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = var.alert_emails
  }

  # Alerta al 100% del budget
  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Actual"

    contact_emails = var.alert_emails
  }

  # Alerta al 100% del forecast (predicción)
  notification {
    enabled        = true
    threshold      = 100
    operator       = "GreaterThan"
    threshold_type = "Forecasted"

    contact_emails = var.alert_emails
  }
}
