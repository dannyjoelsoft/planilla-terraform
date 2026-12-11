# planilla-terraform

Infraestructura de **Planilla Web** en Azure, definida con Terraform (`hashicorp/azurerm ~> 5.0`).

| Repo | Descripción |
|------|-------------|
| [planilla-web](https://github.com/djfernandez/planilla-web) | Paraguas: visión general y `docker-compose` local |
| [planilla-backend](https://github.com/djfernandez/planilla-backend) | API NestJS + Prisma + SQL Server (`planilla-api`) |
| [planilla-frontend](https://github.com/djfernandez/planilla-frontend) | Next.js 15 (`planilla-web`) |
| [planilla-docs](https://github.com/djfernandez/planilla-docs) | Arquitectura (incluye el diagrama de despliegue en Azure) |
| **planilla-terraform** | Este repo |

## Arquitectura en Azure (`envs/dev`)

```mermaid
flowchart TB
  user["Usuarios / Navegador (HTTPS)"] --> ca_web
  tf["Terraform Local / CI"] -. "Key Vault Secrets Officer" .-> kv

  subgraph rg["rg-planilla-westcentralus"]
    subgraph vnet["vnet-planilla-westcentralus-dev (10.20.0.0/16)"]
      subgraph snet_cae["snet-cae-planilla-dev (10.20.0.0/23 · Delegada Microsoft.App/environments)"]
        subgraph cae["cae-planilla-westcentralus-dev (Consumption)"]
          ca_web["ca-planilla-web-dev (:3000 · Ingress externo)"]
          ca_api["ca-planilla-api-dev (:3001 · Ingress interno http://ca-planilla-api-dev)"]
        end
      end
      subgraph snet_pe["snet-pe-planilla-dev (10.20.2.0/24 · Private Endpoints)"]
        pe_sql["pe-sql-planilla-dev"]
        pe_kv["pe-kv-planilla-dev"]
      end
    end

    dns_sql["Private DNS: privatelink.database.windows.net"]
    dns_kv["Private DNS: privatelink.vaultcore.azure.net"]
    sql_srv["Azure SQL Server: sql-planilla-westcentralus-dev (Public access OFF)"]
    sqldb[("Azure SQL DB: planilla-dev (Basic 2 GB)")]
    kv["Key Vault: kv-planilla-dev-xxxx (RBAC)"]
    sa[("Azure Files: stplanilladevxxxx / share 'storage' (5 GB)")]
    acr["ACR Basic: acrplanillawestcentralus (Bootstrap)"]
    law["Log Analytics: law-planilla-westcentralus-dev"]
  end

  ca_web -- "Next.js rewrite /api/v1/* -> http://ca-planilla-api-dev" --> ca_api
  ca_api -- "TCP 1433 (privado)" --> pe_sql --> sql_srv --> sqldb
  ca_api -. "Secretos (privado)" .-> pe_kv --> kv
  ca_api -- "/data/storage (ReadWrite)" --> sa
  dns_sql -. "VNet Link" .- vnet
  dns_kv -. "VNet Link" .- vnet
  ca_web & ca_api -. "AcrPull (UAI)" .-> acr
  cae -.-> law
```

## Estructura

```text
bootstrap/            Estado remoto (RG + Storage Account tfstate + ACR Basic). Se aplica una vez.
envs/
  dev/                Entorno dev (RG compartido, VNet 10.20.0.0/16, SQL Basic 2 GB)
  qa/                 Entorno qa  (RG dedicado, VNet 10.30.0.0/16, SQL Basic 2 GB)
  prd/                Entorno prd (RG dedicado, VNet 10.40.0.0/16, SQL S0 10 GB)
    backend.tf        Configuración de backend remoto azurerm (backend.hcl)
    main.tf           Providers, data sources (RG compartido, ACR), locals e identidad administrada (UAI)
    network.tf        VNet, subredes (snet-cae, snet-pe), Private DNS Zones y Private Endpoints
    sql.tf            Azure SQL Server + Database y firewall condicional
    storage.tf        Storage Account + Azure File Share "storage" (5 GB) montado en ACA
    keyvault.tf       Key Vault (RBAC) + secretos: database-url, jwt-*, admin-password, sql-admin-password
    container_apps.tf Log Analytics, CAE (Consumption), ca-planilla-web-<env> y ca-planilla-api-<env>
    variables.tf      Variables del entorno
    outputs.tf        URLs, IPs privadas, nombre de storage y admin_password (sensitive)
    terraform.tfvars  Parámetros del entorno (ignorado si contiene valores locales)
docker-compose.yml    Orquestación local del stack completo (SQL Server 2022, API y Frontend)
.dockerignore         Exclusión de archivos de Terraform, estados y secretos para Docker
```

| Parámetro | `dev` | `qa` | `prd` |
|---|---|---|---|
| Resource Group | `rg-planilla-westcentralus` | `rg-planilla-westcentralus-qa` | `rg-planilla-westcentralus-prd` |
| State (`tfstate` key) | `dev.tfstate` | `qa.tfstate` | `prd.tfstate` |
| VNet / Subredes | `10.20.0.0/16` (`snet-cae` `/23`, `snet-pe` `/24`) | `10.30.0.0/16` (`snet-cae` `/23`, `snet-pe` `/24`) | `10.40.0.0/16` (`snet-cae` `/23`, `snet-pe` `/24`) |
| Azure SQL Database | `Basic`, `2 GB` (`public_network = false`) | `Basic`, `2 GB` (`public_network = false`) | `S0`, `10 GB` (`public_network = false`) |
| Storage (Azure Files) | `LRS`, cuota `5 GB`, `/data/storage` | `LRS`, cuota `5 GB`, `/data/storage` | `LRS`, cuota `5 GB`, `/data/storage` |
| Réplicas `ca-planilla-api-<env>` | `1–1` (`:3001`, `/api/v1/health`) | `1–1` (`:3001`, `/api/v1/health`) | `1–1` (`:3001`, `/api/v1/health`) |
| Réplicas `ca-planilla-web-<env>` | `1–2` (`:3000`, `/login`) | `1–2` (`:3000`, `/login`) | `1–3` (`:3000`, `/login`) |
| Imagen Web | `planilla-web:v1` (`API_URL=http://ca-planilla-api-dev`) | `planilla-web:qa-v1` (`API_URL=http://ca-planilla-api-qa`) | `planilla-web:prd-v1` (`API_URL=http://ca-planilla-api-prd`) |
| Key Vault | RBAC (`kv_public_network = true` para TF local) | RBAC (`kv_public_network = true` para TF local) | RBAC (`kv_public_network = true` para TF local) |

## Almacenamiento Persistente (Azure Files)

El backend (`ca-planilla-api-dev`) tiene configurado `STORAGE_ROOT=/data/storage`, montado sobre el recurso compartido **Azure Files** (`storage`) definido en `envs/dev/storage.tf` y `envs/dev/container_apps.tf`. Todos los archivos binarios gestionados por `StorageService` persisten fuera del contenedor:

| Carpeta dentro de `/data/storage` | Tipo de archivo |
|---|---|
| `planillas/{userId}/{serie}-{numero}.pdf` | PDFs generados de planillas de movilidad |
| `comprobantes/{userId}/{serie}-{numero}/{timestamp}-{nombre}` | Comprobantes adjuntos por administradores |
| `firmas/{userId}.png` | Rúbricas digitales de usuarios |
| `consentimientos/{userId}.pdf` | PDFs de consentimiento de firma |
| `logos/{empresaId}.{ext}` | Logos de empresas (PNG, JPG o WEBP) |

### Verificar archivos guardados en Azure Files

Desde `envs/dev/` tras desplegar y subir archivos en la aplicación:

```bash
ST=$(terraform output -raw storage_account_name)
SHARE=$(terraform output -raw storage_share_name)

# Listar carpetas raíz en el File Share (requiere rol Storage File Data Privileged Reader o clave de cuenta)
az storage file list --account-name $ST --share-name $SHARE --auth-mode key -o table

# Listar subcarpetas específicas (ej. firmas o planillas)
az storage file list --account-name $ST --share-name $SHARE --path firmas --auth-mode key -o table
az storage file list --account-name $ST --share-name $SHARE --path planillas --auth-mode key -o table
```

## Entorno local con Docker Compose

Para validar la aplicación localmente antes de desplegar en Azure:

```bash
# Levantar SQL Server 2022, backend y frontend en segundo plano
docker-compose up -d --build

# Ver logs de los servicios
docker-compose logs -f

# Detener los contenedores y conservar datos en volúmenes
docker-compose down
```

- **Frontend**: `http://localhost:3000`
- **API Backend**: `http://localhost:3001/api/v1/health`
- **SQL Server 2022**: `localhost:1433`
- **Archivos**: Montados en el volumen `storage_data` en `/data/storage`.

## Requisitos

- Terraform >= 1.9 (`.terraform-version`)
- Azure CLI con `az login` y permisos **Owner** (o **Contributor + User Access Administrator**) para crear role assignments
- Resource providers registrados en la suscripción (en `azurerm ~> 5.0` no se registran automáticamente): `Microsoft.App`, `Microsoft.Network`, `Microsoft.Sql`, `Microsoft.Storage`, `Microsoft.KeyVault`, `Microsoft.ContainerRegistry`, `Microsoft.OperationalInsights`
- Docker para construir y subir las imágenes al ACR

## Despliegue en Azure paso a paso

### 1. Bootstrap: estado remoto y ACR (una sola vez)

```bash
cd bootstrap
terraform init
terraform apply
terraform output -raw backend_hcl
```

Copia el bloque `backend_hcl` resultante en `envs/dev/backend.hcl`.

### 2. Construir y subir imágenes al ACR

> **Importante:** `planilla-frontend/Dockerfile` resuelve `API_URL` en **tiempo de build** para los rewrites de Next.js (`/api/v1/*`). Debes construir una imagen por entorno apuntando al nombre interno de su API (`http://ca-planilla-api-<env>`).

```bash
ACR=$(cd bootstrap && terraform output -raw container_registry_name)
az acr login --name $ACR

# Backend (compartido entre dev, qa y prd)
docker build -t $ACR.azurecr.io/planilla-api:v1 ../planilla-backend
docker push $ACR.azurecr.io/planilla-api:v1

# Frontend por entorno (Next.js 15 resuelve API_URL en build time)
docker build --build-arg API_URL=http://ca-planilla-api-dev -t $ACR.azurecr.io/planilla-web:v1 ../planilla-frontend
docker push $ACR.azurecr.io/planilla-web:v1

docker build --build-arg API_URL=http://ca-planilla-api-qa -t $ACR.azurecr.io/planilla-web:qa-v1 ../planilla-frontend
docker push $ACR.azurecr.io/planilla-web:qa-v1

docker build --build-arg API_URL=http://ca-planilla-api-prd -t $ACR.azurecr.io/planilla-web:prd-v1 ../planilla-frontend
docker push $ACR.azurecr.io/planilla-web:prd-v1
```

### 3. Desplegar el entorno (`dev`, `qa` o `prd`)

```bash
cd envs/qa   # o envs/dev / envs/prd
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

### 4. Consultar salidas del despliegue

```bash
terraform output web_app_url
terraform output api_internal_url
terraform output admin_email
terraform output -raw admin_password
terraform output storage_account_name
terraform output storage_share_name
```

## Seguridad y Notas

- **Aislamiento de red**: `ca-planilla-api-dev` y `ca-planilla-web-dev` corren inyectados en la VNet (`snet-cae-planilla-dev`). La API tiene ingress interno (`external_enabled = false`) y se comunica con Azure SQL y Key Vault mediante **Private Endpoints** (`snet-pe-planilla-dev`) y **Private DNS Zones**.
- **SQL Server**: `public_network_access_enabled = false` por defecto; solo es accesible desde la VNet.
- **Key Vault**: mantiene `kv_public_network_access_enabled = true` por defecto para que Terraform ejecutado localmente pueda crear y actualizar los secretos (`database-url`, `jwt-access-secret`, `jwt-refresh-secret`, `admin-password`, `sql-admin-password`). En tiempo de ejecución, `ca-planilla-api-dev` resuelve el Key Vault hacia su Private Endpoint usando la identidad administrada (`Key Vault Secrets User`).
- **Propagación de RBAC**: en el primer `apply`, la creación de secretos o apps puede tardar 1–2 minutos mientras se propagan los role assignments; si falla por permisos recién asignados, vuelve a ejecutar `terraform apply`.
- **Migraciones**: `docker-entrypoint.sh` ejecuta `npx prisma migrate deploy` y `node prisma/seed.js` al arrancar `ca-planilla-api-dev`, por eso `api_max_replicas` se mantiene en `1` en `dev`.
