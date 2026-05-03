locals {
  # ── Leídos 100% de variables de entorno ──────────────────────────────────────
  # Copiá .env.example → .env y completá los valores antes de correr terragrunt.
  subscription_id = get_env("ARM_SUBSCRIPTION_ID")   # ID de tu suscripción Azure
  project         = get_env("TF_VAR_project")        # ej: "itsc"
  environment     = get_env("TF_VAR_environment")    # ej: "dev"
  location        = get_env("TF_VAR_location")       # ej: "brazilsouth"

  # Nombre del storage account: solo lowercase, max 24 chars
  # Sufijo del subscription ID para evitar colisiones entre proyectos con el mismo nombre
  # NOTA: Si ya creaste el SA con el nombre anterior (sttfstate<project>001), ver seccion "Migrar tfstate" en el README
  sa_name = "sttfstate${local.project}${substr(replace(local.subscription_id, "-", ""), 0, 6)}"
}

# Remote state en Azure Blob Storage
remote_state {
  backend = "azurerm"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    resource_group_name  = "rg-tfstate-${local.project}"
    storage_account_name = local.sa_name
    container_name       = "tfstate"
    key                  = "${path_relative_to_include()}/terraform.tfstate"
    subscription_id      = local.subscription_id
  }
}

# Provider inyectado en todos los módulos automáticamente
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.110"
    }
  }
  required_version = ">= 1.5"
}

provider "azurerm" {
  features {}
  subscription_id = "${local.subscription_id}"
}
EOF
}

inputs = {
  location    = local.location
  project     = local.project
  environment = local.environment
  tags = {
    proyecto  = "efcore-${local.project}"
    entorno   = local.environment
    managed_by = "terragrunt"
  }
}
