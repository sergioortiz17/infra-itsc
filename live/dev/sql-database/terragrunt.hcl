include "root" {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../modules/sql-database"
}

locals {
  # IP del desarrollador actual — leída de variable de entorno
  # export TF_VAR_my_ip="x.x.x.x"  (podés ver tu IP en: curl ifconfig.me)
  my_ip_name = get_env("TF_VAR_developer_name", "developer")
  my_ip      = get_env("TF_VAR_my_ip", "")

  # IPs fijas del equipo (una vez conocidas, se agregan acá en PR)
  team_ips = {
    # "nombre-apellido" = "x.x.x.x"   # ← agregar vía PR
  }

  # Mergeamos IP del desarrollador actual + IPs fijas del equipo
  all_ips = local.my_ip != "" ? merge(local.team_ips, { (local.my_ip_name) = local.my_ip }) : local.team_ips
}

inputs = {
  resource_group_name = "rg-${get_env("TF_VAR_project")}"
  server_name         = "sql-server-${get_env("TF_VAR_project")}"
  database_name       = "${get_env("TF_VAR_environment")}-db-efcore-${get_env("TF_VAR_project")}"
  max_size_gb         = 32

  # Secrets via variables de entorno — nunca hardcodeados
  admin_username = get_env("TF_VAR_admin_username")
  admin_password = get_env("TF_VAR_admin_password")

  allowed_ips          = local.all_ips
  allow_azure_services = true
}
