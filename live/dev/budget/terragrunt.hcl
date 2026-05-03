include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../modules/budget"
}

locals {
  # Calcula automáticamente el primer día del mes en curso en formato RFC3339
  # Funciona sin importar quién lo corra ni en qué mes
  today      = timestamp()
  year       = formatdate("YYYY", local.today)
  month      = formatdate("MM", local.today)
  start_date = "${local.year}-${local.month}-01T00:00:00Z"
}

inputs = {
  budget_name  = "budget-${get_env("TF_VAR_project")}-${get_env("TF_VAR_environment")}"
  amount       = tonumber(get_env("TF_VAR_budget_amount", "5"))
  start_date   = local.start_date

  # Emails separados por coma en la variable de entorno
  # No usar prefijo TF_VAR_ para listas: Terraform intentaria parsear el valor como HCL y fallaria con el @
  alert_emails = split(",", get_env("INFRA_ALERT_EMAILS"))
}
