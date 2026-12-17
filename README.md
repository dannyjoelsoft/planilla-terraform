# planilla-terraform

Infraestructura de **Planilla Web** en Azure, definida con Terraform (`hashicorp/azurerm ~> 5.0`).

| Repo | Descripción |
|------|-------------|
| [planilla-web](https://github.com/djfernandez/planilla-web) | Paraguas: visión general y `docker-compose` local |
| [planilla-backend](https://github.com/djfernandez/planilla-backend) | API NestJS + Prisma + SQL Server (`planilla-api`) |
| [planilla-frontend](https://github.com/djfernandez/planilla-frontend) | Next.js 15 (`planilla-web`) |
| [planilla-docs](https://github.com/djfernandez/planilla-docs) | Arquitectura (incluye el diagrama de despliegue en Azure) |
| **planilla-terraform** | Este repo |

## Arquitectura en Azure (CAE compartido en `dev`)

`dev` crea y administra la red, las Private DNS Zones, el Log Analytics Workspace y el **Container Apps Environment** (`cae-planilla-westcentralus-dev`). Los entornos `qa` y `prd` reutilizan esa infraestructura compartida (`shared_environment_name = "dev"`) y mantienen aislados sus Container Apps, SQL Server/DB, Key Vault, Storage Account (Azure Files), Managed Identity y Private Endpoints.

```mermaid
flowchart TB
  user["Usuarios / Navegador (HTTPS)"] --> ca_web_dev & ca_web_qa & ca_web_prd
  tf["Terraform Local / CI"] -. "Key Vault Secrets Officer" .-> kv

  subgraph rg["rg-planilla-westcentralus"]
    subgraph vnet["vnet-planilla-westcentralus-dev (10.20.0.0/16 · dueño: dev)"]
      subgraph snet_cae["snet-cae-planilla-dev (10.20.0.0/23 · Delegada Microsoft.App/environments)"]
        subgraph cae["cae-planilla-westcentralus-dev (Consumption · compartido dev/qa/prd)"]
          ca_web_dev["ca-planilla-web-dev (:3000)"] --> ca_api_dev["ca-planilla-api-dev (:3001)"]
          ca_web_qa["ca-planilla-web-qa (:3000)"] --> ca_api_qa["ca-planilla-api-qa (:3001)"]
          ca_web_prd["ca-planilla-web-prd (:3000)"] --> ca_api_prd["ca-planilla-api-prd (:3001)"]
        end
      end
      subgraph snet_pe["snet-pe-planilla-dev (10.20.2.0/24 · Private Endpoints dev/qa/prd)"]
        pe_sql["pe-sql-planilla-<env>"]
        pe_kv["pe-kv-planilla-<env>"]
      end
    end

    dns_sql["Private DNS: privatelink.database.windows.net (dueño: dev)"]
    dns_kv["Private DNS: privatelink.vaultcore.azure.net (dueño: dev)"]
    sql_srv["Azure SQL Server + DB: sqldb-planilla-<env> (Public access OFF)"]
    kv["Key Vault: kv-planilla-<env>-xxxx (RBAC)"]
    sa[("Azure Files: stplanilla<env>xxxx / share 'storage' (5 GB)")]
    acr["ACR Basic: acrplanillawestcentralus (Bootstrap)"]
    law["Log Analytics: law-planilla-westcentralus-dev (dueño: dev)"]
  end

  ca_api_dev & ca_api_qa & ca_api_prd -- "TCP 1433 (privado)" --> pe_sql --> sql_srv
  ca_api_dev & ca_api_qa & ca_api_prd -. "Secretos (privado)" .-> pe_kv --> kv
  ca_api_dev & ca_api_qa & ca_api_prd -- "/data/storage (ReadWrite)" --> sa
  dns_sql -. "VNet Link" .- vnet
  dns_kv -. "VNet Link" .- vnet
  ca_web_dev & ca_api_dev & ca_web_qa & ca_api_qa & ca_web_prd & ca_api_prd -. "AcrPull (UAI)" .-> acr
  cae -.-> law
```

## Estructura

```text
bootstrap/                      Estado remoto (RG + Storage Account tfstate + ACR Basic). Se aplica una vez.
modules/
  planilla_env/                 Módulo reutilizable compartido por dev, qa y prd
    main.tf                     Providers requeridos, data sources (RG, ACR), locals, UAI y AcrPull
    network.tf                  VNet, subredes (snet-cae, snet-pe), Private DNS Zones y Private Endpoints
    sql.tf                      Azure SQL Server + Database sqldb-planilla-<env> y firewall condicional
    storage.tf                  Storage Account + Azure File Share "storage" (5 GB) montado en ACA
    keyvault.tf                 Key Vault (RBAC) + secretos: database-url, jwt-*, admin-password, sql-admin-password
    container_apps.tf           Log Analytics, CAE (Consumption), ca-planilla-web-<env> y ca-planilla-api-<env>
    variables.tf                Variables del módulo
    outputs.tf                  Salidas del módulo
envs/
  dev/ | qa/ | prd/             Wrappers mínimos por ambiente (sin duplicar recursos)
    backend.tf                  Configuración de backend remoto azurerm (backend.hcl)
    backend.hcl                 Llave de estado aislada por ambiente (ignorado en git)
    main.tf                     Provider azurerm e invocación a module "env" (../../modules/planilla_env)
    moved.tf                    Bloques moved {} para migrar tfstate existente sin destruir recursos
    variables.tf                Variables con defaults específicos del ambiente
    outputs.tf                  Re-exporta salidas de module.env
    terraform.tfvars            Valores reales del ambiente (ignorado en git)
docker-compose.yml              Orquestación local del stack completo (SQL Server 2022, API y Frontend)
.dockerignore                   Exclusión de archivos de Terraform, estados y secretos para Docker
```

> **Sobre `moved.tf`:** Protege los ambientes ya desplegados al mover los recursos raíz hacia `module.env.*` (`0 to destroy` en `terraform plan`). Una vez aplicado `terraform apply` en los 3 ambientes, puedes eliminar `moved.tf`.

| Parámetro | `dev` | `qa` | `prd` |
|---|---|---|---|
| Resource Group | `rg-planilla-westcentralus` | `rg-planilla-westcentralus` | `rg-planilla-westcentralus` |
| State (`tfstate` key) | `dev.tfstate` | `qa/terraform.tfstate` | `prd/terraform.tfstate` |
| CAE & Log Analytics | Crea `cae-planilla-westcentralus-dev` y `law-...-dev` | Reutiliza `cae-...-dev` y `law-...-dev` (`shared_environment_name = "dev"`) | Reutiliza `cae-...-dev` y `law-...-dev` (`shared_environment_name = "dev"`) |
| VNet / Subredes | Crea `10.20.0.0/16` (`snet-cae` `/23`, `snet-pe` `/24`) | Reutiliza `vnet-planilla-westcentralus-dev` (`snet-pe`) | Reutiliza `vnet-planilla-westcentralus-dev` (`snet-pe`) |
| Azure SQL Database | `Basic`, `2 GB` (`public_network = false`) | `Basic`, `2 GB` (`public_network = false`) | `S0`, `10 GB` (`public_network = false`) |
| Storage (Azure Files) | `LRS`, `5 GB`, mount CAE `storage` -> `/data/storage` | `LRS`, `5 GB`, mount CAE `storage-qa` -> `/data/storage` | `LRS`, `5 GB`, mount CAE `storage-prd` -> `/data/storage` |
| Réplicas `ca-planilla-api-<env>` | `1–1` (`:3001`, `/api/v1/health`) | `1–1` (`:3001`, `/api/v1/health`) | `1–1` (`:3001`, `/api/v1/health`) |
| Réplicas `ca-planilla-web-<env>` | `1–2` (`:3000`, `/login`) | `1–2` (`:3000`, `/login`) | `1–3` (`:3000`, `/login`) |
| Imagen API | `planilla-api-dev:v1` | `planilla-api-qa:v1` | `planilla-api-prd:v1` |
| Imagen Web | `planilla-web-dev:v1` (`API_URL=http://ca-planilla-api-dev`) | `planilla-web-qa:v1` (`API_URL=http://ca-planilla-api-qa`) | `planilla-web-prd:v1` (`API_URL=http://ca-planilla-api-prd`) |
| Key Vault | RBAC (`kv_public_network = true` para TF local) | RBAC (`kv_public_network = true` para TF local) | RBAC (`kv_public_network = true` para TF local) |

## Almacenamiento Persistente (Azure Files)

El backend (`ca-planilla-api-<env>`) tiene configurado `STORAGE_ROOT=/data/storage`, montado sobre el recurso compartido **Azure Files** (`storage`) definido en `modules/planilla_env/storage.tf` y `modules/planilla_env/container_apps.tf`. Todos los archivos binarios gestionados por `StorageService` persisten fuera del contenedor:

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

# Backend por entorno
docker build -t $ACR.azurecr.io/planilla-api-dev:v1 ../planilla-backend
docker push $ACR.azurecr.io/planilla-api-dev:v1

docker build -t $ACR.azurecr.io/planilla-api-qa:v1 ../planilla-backend
docker push $ACR.azurecr.io/planilla-api-qa:v1

docker build -t $ACR.azurecr.io/planilla-api-prd:v1 ../planilla-backend
docker push $ACR.azurecr.io/planilla-api-prd:v1

# Frontend por entorno (Next.js 15 resuelve API_URL en build time)
docker build --build-arg API_URL=http://ca-planilla-api-dev -t $ACR.azurecr.io/planilla-web-dev:v1 ../planilla-frontend
docker push $ACR.azurecr.io/planilla-web-dev:v1

docker build --build-arg API_URL=http://ca-planilla-api-qa -t $ACR.azurecr.io/planilla-web-qa:v1 ../planilla-frontend
docker push $ACR.azurecr.io/planilla-web-qa:v1

docker build --build-arg API_URL=http://ca-planilla-api-prd -t $ACR.azurecr.io/planilla-web-prd:v1 ../planilla-frontend
docker push $ACR.azurecr.io/planilla-web-prd:v1
```

### 3. Desplegar el entorno (`dev` primero, luego `qa` y `prd`)

> **Orden obligatorio:** `dev` es dueño de `cae-planilla-westcentralus-dev`, la VNet (`10.20.0.0/16`), las Private DNS Zones y Log Analytics. Debes aplicar `envs/dev` **antes** de desplegar `envs/qa` o `envs/prd`. Del mismo modo, ejecutar `terraform destroy` en `dev` afectará o será bloqueado por los Container Apps y Private Endpoints activos de `qa` y `prd`.

```bash
cd envs/dev   # 1. Aplicar dev primero; luego envs/qa o envs/prd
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
