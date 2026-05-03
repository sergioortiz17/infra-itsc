# infra-itsc

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-7B42BC?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![Terragrunt](https://img.shields.io/badge/Terragrunt-%3E%3D0.55-1A1A2E?logo=gruntwork&logoColor=white)](https://terragrunt.gruntwork.io)
[![Azure](https://img.shields.io/badge/Azure-SQL%20Database-0078D4?logo=microsoftazure&logoColor=white)](https://azure.microsoft.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![IaC](https://img.shields.io/badge/IaC-Terragrunt-orange)](https://terragrunt.gruntwork.io)

> **Template de infraestructura para la Tesis del curso de Desarrollo de Software — ITSC**
>
> Este repositorio es un punto de partida para que los equipos de la materia puedan
> aprovisionar su base de datos Azure SQL de forma reproducible, versionada y **100% gratuita**,
> sin importar quien del equipo lo ejecute ni en que cuenta de Azure lo haga.

---

## Tabla de contenidos

- [Que hace este repo?](#que-hace-este-repo)
- [Arquitectura](#arquitectura)
- [Prerequisitos](#prerequisitos)
- [Configuracion inicial](#configuracion-inicial)
- [Primer deploy (bootstrap)](#primer-deploy-bootstrap)
- [Deploy de la infraestructura](#deploy-de-la-infraestructura)
- [Agregar IPs del equipo](#agregar-ips-del-equipo)
- [Comandos utiles](#comandos-utiles)
- [Estructura del repo](#estructura-del-repo)
- [Preguntas frecuentes](#preguntas-frecuentes)

---

## Que hace este repo?

Aprovisiona automaticamente con un solo comando:

| Recurso | Descripcion |
|---------|-------------|
| **Azure SQL Database** | Tier gratuito — 100k vCore-segundos + 32 GB/mes |
| **SQL Server logico** | Serverless Gen5, 0.5-1 vCore |
| **Reglas de firewall** | IP de cada integrante del equipo + servicios Azure |
| **Alerta de budget** | Notificacion a $4 (80%) y $5 (100%) via email |
| **Remote state** | tfstate guardado en Azure Blob Storage |

Todo parametrizado: **cambias las variables de entorno y funciona en cualquier cuenta Azure**.

---

## Arquitectura

```
+---------------------------------------------+
|           Azure Subscription                |
|                                             |
|  +-----------------+  +------------------+  |
|  |  rg-tfstate-*   |  |     rg-itsc      |  |
|  |                 |  |                  |  |
|  |  Storage Acct   |  |  SQL Server      |  |
|  |  +- tfstate     |  |  +- SQL Database |  |
|  |     container   |  |     (free tier)  |  |
|  +-----------------+  +------------------+  |
|                                             |
|  +-------------------------------------------+
|  |  Budget Alert ($5/mes)                    |
|  |  -> 80%  -> email del equipo              |
|  |  -> 100% -> email del equipo              |
|  +-------------------------------------------+
+---------------------------------------------+
```

---

## Prerequisitos

Instala las siguientes herramientas antes de empezar:

```bash
# macOS (recomendado con tfenv/tgenv para respetar las versiones del repo)
brew install tfenv tgenv azure-cli
tfenv install   # lee .terraform-version automaticamente
tgenv install   # lee .terragrunt-version automaticamente

# Alternativa: instalar directamente
brew install terraform terragrunt azure-cli

# Verificar versiones
terraform --version   # >= 1.9.8
terragrunt --version  # >= 0.67.15
az --version
```

> **Windows:** Usa [WSL2](https://docs.microsoft.com/windows/wsl/) o
> [Chocolatey](https://chocolatey.org/): `choco install terraform terragrunt azure-cli`

---

## Configuracion inicial

Este paso lo hace **cada integrante del equipo** en su maquina.

### 1. Clonar el repo

```bash
git clone https://github.com/sergioortiz17/infra-itsc.git
cd infra-itsc
```

### 2. Loguearte en Azure CLI

```bash
az login
```

Se abre el navegador automaticamente. Inicia sesion con tu cuenta de Microsoft/universitaria.
Una vez logueado, la terminal muestra las suscripciones disponibles. Verifica que estes en la correcta:

```bash
# Ver todas tus suscripciones
az account list --output table

# Ejemplo de output:
# Name                    CloudName    SubscriptionId                        State
# ----------------------  -----------  ------------------------------------  -------
# Azure subscription 1    AzureCloud   xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx  Enabled

# Si tenes varias, selecciona la que queres usar
az account set --subscription "Azure subscription 1"

# Confirmar cual esta activa
az account show --output table
```

### 3. Obtener tu Subscription ID

```bash
# Una linea — copia directo al portapapeles
az account show --query id --output tsv
```

Guarda ese valor, lo vas a necesitar en el siguiente paso.

### 4. Obtener tu IP actual

```bash
curl -s ifconfig.me
```

### 5. Crear el archivo de variables

```bash
cp .env.example .env
```

Abre `.env` y completa **todos** los valores con los datos obtenidos arriba:

```bash
# Subscription ID obtenido con: az account show --query id --output tsv
ARM_SUBSCRIPTION_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx

TF_VAR_project=itsc
TF_VAR_environment=dev
TF_VAR_location=brazilsouth

TF_VAR_admin_username=adminsqlserver
TF_VAR_admin_password=CambiaEstaPassword123!

# Nombre descriptivo + IP obtenida con: curl -s ifconfig.me
TF_VAR_developer_name=tu-nombre-mac
TF_VAR_my_ip=xxx.xxx.xxx.xxx

TF_VAR_budget_amount=5
TF_VAR_alert_emails=tu@email.com
```

### 6. Cargar las variables en la sesion

```bash
source .env
```

> **Tip:** Agrega `source ~/ruta/infra-itsc/.env` a tu `.zshrc` o `.bashrc` para no tener que repetirlo cada vez que abris una terminal nueva.

Verifica que todo este cargado correctamente:

```bash
# Debe mostrar tu subscription ID
echo $ARM_SUBSCRIPTION_ID

# Debe mostrar tu IP
echo $TF_VAR_my_ip
```

---

## Primer deploy (bootstrap)

> **IMPORTANTE: Este paso solo se ejecuta UNA vez** por proyecto, quien crea el repo lo hace primero.
> Los demas integrantes lo saltean y van directo al siguiente paso.

El bootstrap crea el Storage Account donde Terraform guarda el estado remoto (tfstate).

```bash
chmod +x bootstrap/bootstrap.sh
./bootstrap/bootstrap.sh
```

El script muestra la configuracion y pide confirmacion antes de crear nada. Es idempotente:
si los recursos ya existen, los detecta y los omite sin error.

---

## Deploy de la infraestructura

Una vez hecho el bootstrap (o si ya existe el Storage Account):

```bash
# Deployar TODO de una vez
cd live/dev
terragrunt run-all apply
```

O modulo por modulo si preferis mas control:

```bash
# Solo la base de datos
cd live/dev/sql-database
terragrunt apply

# Solo el budget alert
cd live/dev/budget
terragrunt apply
```

Al finalizar, Terragrunt muestra los outputs:

```
Outputs:

server_fqdn      = "sql-server-itsc.database.windows.net"
database_name    = "dev-db-efcore-itsc"
connection_string = (sensitive)
```

Para ver el connection string:

```bash
terragrunt output -raw connection_string
```

---

## Importar recursos ya creados

Si ya creaste la DB manualmente o con un deploy anterior, importa los recursos al estado:

```bash
cd live/dev/sql-database

# 1. Resource Group
terragrunt import azurerm_resource_group.this \
  "/subscriptions/$ARM_SUBSCRIPTION_ID/resourceGroups/rg-$TF_VAR_project"

# 2. SQL Server
terragrunt import azurerm_mssql_server.this \
  "/subscriptions/$ARM_SUBSCRIPTION_ID/resourceGroups/rg-$TF_VAR_project/providers/Microsoft.Sql/servers/sql-server-$TF_VAR_project"

# 3. Base de datos
terragrunt import azurerm_mssql_database.this \
  "/subscriptions/$ARM_SUBSCRIPTION_ID/resourceGroups/rg-$TF_VAR_project/providers/Microsoft.Sql/servers/sql-server-$TF_VAR_project/databases/${TF_VAR_environment}-db-efcore-$TF_VAR_project"

# 4. Regla de firewall AllowAzureServices
terragrunt import 'azurerm_mssql_firewall_rule.allow_azure_services[0]' \
  "/subscriptions/$ARM_SUBSCRIPTION_ID/resourceGroups/rg-$TF_VAR_project/providers/Microsoft.Sql/servers/sql-server-$TF_VAR_project/firewallRules/AllowAzureServices"
```

Luego ejecuta `terragrunt plan` para verificar que no haya diferencias.

---

## Agregar IPs del equipo

Cada integrante que quiera conectarse desde su maquina tiene dos opciones:

### Opcion A — Temporal (solo para tu sesion actual)

```bash
export TF_VAR_developer_name="nombre-apellido-pc"
export TF_VAR_my_ip=$(curl -s ifconfig.me)
cd live/dev/sql-database
terragrunt apply
```

### Opcion B — Permanente (via Pull Request)

Edita `live/dev/sql-database/terragrunt.hcl` y agrega la IP en `team_ips`:

```hcl
team_ips = {
  "sergio-mac"    = "148.x.x.x"
  "juan-windows"  = "200.x.x.x"   # <- nueva IP
}
```

Haz un PR, el resto del equipo lo revisa y mergea. Luego:

```bash
cd live/dev/sql-database
terragrunt apply
```

---

## Comandos utiles

```bash
# Ver estado actual de la infraestructura
terragrunt show

# Ver outputs (server, DB name, etc.)
terragrunt output

# Ver que cambiaria sin aplicar
terragrunt plan

# CUIDADO: destruye TODO incluyendo la DB
terragrunt run-all destroy

# Refrescar estado sin cambiar nada
terragrunt refresh

# Ver tu IP actual
curl -s ifconfig.me
```

---

## Estructura del repo

```
infra-itsc/
|
+-- .env.example                    # Plantilla de variables — copia como .env
+-- .gitignore
+-- .terraform-version              # Version de Terraform para tfenv
+-- .terragrunt-version             # Version de Terragrunt para tgenv
+-- terragrunt.hcl                  # Config raiz: remote state + provider Azure
|
+-- bootstrap/
|   +-- bootstrap.sh                # Crea el Storage Account para el tfstate (1 vez)
|
+-- live/                           # Entornos desplegables
|   +-- dev/
|       +-- sql-database/
|       |   +-- terragrunt.hcl      # Instancia la DB con parametros del equipo
|       +-- budget/
|           +-- terragrunt.hcl      # Configura la alerta de $5 USD
|
+-- modules/                        # Modulos reutilizables (no se ejecutan directo)
    +-- sql-database/
    |   +-- main.tf                 # Azure SQL Server + Database + Firewall rules
    |   +-- variables.tf
    |   +-- outputs.tf
    +-- budget/
        +-- main.tf                 # Consumption Budget con alertas por email
        +-- variables.tf
        +-- outputs.tf
```

---

## Troubleshooting

### ERROR: Falta ARM_SUBSCRIPTION_ID al correr bootstrap.sh

**Sintoma:**
```
./bootstrap/bootstrap.sh: line 14: ARM_SUBSCRIPTION_ID: ERROR: Falta ARM_SUBSCRIPTION_ID
```

**Causa:** Las variables del `.env` estan asignadas en la sesion pero no exportadas al subshell del script.

**Solucion:** Asegurate de que cada linea del `.env` tenga `export` al principio:
```bash
export ARM_SUBSCRIPTION_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
export TF_VAR_project=itsc
# ...
```
Luego cargalas antes de ejecutar:
```bash
source .env && ./bootstrap/bootstrap.sh
```

---

### SubscriptionNotFound al crear el Storage Account

**Sintoma:**
```
(SubscriptionNotFound) Subscription xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx was not found.
```

**Causa:** El proveedor `Microsoft.Storage` no esta registrado en la suscripcion. Esto ocurre en suscripciones nuevas o de estudiante donde los proveedores no se registran automaticamente.

**Solucion:** Registrar el proveedor y esperar a que quede activo:
```bash
az provider register --namespace Microsoft.Storage

# Esperar hasta que diga "Registered" (1-5 minutos)
until az provider show --namespace Microsoft.Storage --query registrationState --output tsv | grep -q "Registered"; do
  sleep 10
done && echo "Listo!"
```
Una vez registrado, volver a correr el bootstrap.

---

### Failed to resolve al crear el container

**Sintoma:**
```
HTTPSConnection: Failed to resolve 'sttfstate....blob.core.windows.net'
```

**Causa:** El Storage Account todavia no existe (la creacion fallo antes) y el comando del container intenta conectarse a un host inexistente.

**Solucion:** Es consecuencia del error anterior. Resolver primero el `SubscriptionNotFound` y volver a correr el bootstrap — al ser idempotente detecta lo que falta y solo crea lo que no existe.

---

## Preguntas frecuentes

**Esto me va a cobrar algo?**
No, siempre que `TF_VAR_budget_amount=5` y el comportamiento al agotar los vCore-segundos
sea `AutoPause`. El budget alert te avisa por email antes de que llegues a $5.

**Puedo usarlo con mi propia cuenta de Azure?**
Si, eso es exactamente para lo que esta disenado. Solo cambias `ARM_SUBSCRIPTION_ID`
en tu `.env` y listo.

**Donde se guarda la contrasena de la DB?**
Solo en tu `.env` local y en las variables de entorno de tu sesion. Nunca se commitea al repo.

**Que pasa si se agotan los 100k vCore-segundos?**
La DB se pausa automaticamente hasta el primer dia del mes siguiente. No se cobra nada extra.

**Como conecto la DB desde DBeaver?**
- Host: el valor de `terragrunt output server_fqdn`
- Port: `1433`
- Database: el valor de `terragrunt output database_name`
- Auth: SQL Server Authentication
- User/Password: los que pusiste en `.env`
- Marcar "Trust Server Certificate"

---

## Licencia

MIT — libre para usar, modificar y distribuir en proyectos academicos.

---

<div align="center">
  Hecho para el curso de <strong>Desarrollo de Software — ITSC</strong>
</div>
