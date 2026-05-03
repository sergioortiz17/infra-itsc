#!/bin/bash
# bootstrap.sh — Crea el Storage Account para el tfstate ANTES de correr terragrunt.
# Solo se ejecuta UNA vez por proyecto/suscripcion. Es idempotente: si los recursos
# ya existen, los detecta y los omite sin error.
#
# Requisito previo: estar logueado con "az login" antes de ejecutar este script.
#
# Uso:
#   source .env
#   ./bootstrap/bootstrap.sh

set -e

# ── Validar variables de entorno requeridas ───────────────────────────────────
: "${ARM_SUBSCRIPTION_ID:?ERROR: Falta ARM_SUBSCRIPTION_ID. Copia .env.example a .env y completalo}"
: "${TF_VAR_project:?ERROR: Falta TF_VAR_project}"
: "${TF_VAR_location:?ERROR: Falta TF_VAR_location}"

SUBSCRIPTION_ID="$ARM_SUBSCRIPTION_ID"
PROJECT="$TF_VAR_project"
LOCATION="$TF_VAR_location"
RG_NAME="rg-tfstate-${PROJECT}"
CONTAINER_NAME="tfstate"

# Mismo calculo de nombre que terragrunt.hcl: subscription suffix para evitar colisiones
SUB_SUFFIX="${SUBSCRIPTION_ID//-/}"
SUB_SUFFIX="${SUB_SUFFIX:0:6}"
SA_NAME="sttfstate${PROJECT}${SUB_SUFFIX}"

echo ""
echo "Configuracion:"
echo "   Subscription    : $SUBSCRIPTION_ID"
echo "   Project         : $PROJECT"
echo "   Location        : $LOCATION"
echo "   Resource Group  : $RG_NAME"
echo "   Storage Account : $SA_NAME"
echo ""

read -p "Continuar? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
  echo "Cancelado."
  exit 0
fi

echo "Seleccionando suscripcion..."
az account set --subscription "$SUBSCRIPTION_ID"
echo "   OK - Subscription: $(az account show --query name --output tsv)"

echo "Verificando Resource Group para tfstate..."
if az group show --name "$RG_NAME" --subscription "$SUBSCRIPTION_ID" &>/dev/null; then
  echo "   OK - Ya existe: $RG_NAME"
else
  echo "   Creando Resource Group..."
  az group create \
    --name "$RG_NAME" \
    --location "$LOCATION" \
    --subscription "$SUBSCRIPTION_ID" \
    --tags proyecto="efcore-${PROJECT}" entorno="bootstrap" managed_by="manual" \
    --output none
fi

echo "Verificando Storage Account..."
if az storage account show --name "$SA_NAME" --resource-group "$RG_NAME" &>/dev/null; then
  echo "   OK - Ya existe: $SA_NAME"
else
  echo "   Creando Storage Account..."
  az storage account create \
    --name "$SA_NAME" \
    --resource-group "$RG_NAME" \
    --location "$LOCATION" \
    --sku Standard_LRS \
    --kind StorageV2 \
    --min-tls-version TLS1_2 \
    --allow-blob-public-access false \
    --output none
fi

echo "Verificando container para tfstate..."
if az storage container show \
     --name "$CONTAINER_NAME" \
     --account-name "$SA_NAME" \
     --auth-mode login &>/dev/null; then
  echo "   OK - Ya existe: $CONTAINER_NAME"
else
  echo "   Creando container..."
  az storage container create \
    --name "$CONTAINER_NAME" \
    --account-name "$SA_NAME" \
    --auth-mode login \
    --output none
fi

echo ""
echo "Bootstrap completo!"
echo "   Resource Group  : $RG_NAME"
echo "   Storage Account : $SA_NAME"
echo "   Container       : $CONTAINER_NAME"
echo ""
echo "Siguiente paso:"
echo "   cd live/dev && terragrunt run-all apply"
