# planilla-terraform

Infraestructura de **Planilla Web** en Azure, definida con Terraform (`hashicorp/azurerm ~> 5.0`).

| Repo | Descripción |
|------|-------------|
| [planilla-web](https://github.com/djfernandez/planilla-web) | Paraguas: visión general y `docker-compose` local |
| [planilla-backend](https://github.com/djfernandez/planilla-backend) | API NestJS + Prisma + SQL Server (`planilla-api`) |
| [planilla-frontend](https://github.com/djfernandez/planilla-frontend) | Next.js 15 (`planilla-web`) |
| [planilla-docs](https://github.com/djfernandez/planilla-docs) | Arquitectura (incluye el diagrama de despliegue en Azure) |
| **planilla-terraform** | Este repo |

## Arquitectura en Azure (`bootstrap/` + 3 CAEs + 1 SQL Server / 3 BDs)

El stack `bootstrap/` administra la base compartida (**Resource Group, Storage Account del `tfstate`, ACR Basic, VNet `10.20.0.0/16`, subred `snet-pe` `/24`, Private DNS Zones, 1 Azure SQL Server lógico `sql-planilla-westcentralus` con su Private Endpoint y un Key Vault compartido para `sql-admin-password`**). Cada ambiente (`dev`, `qa`, `prd`) despliega su propio **Container Apps Environment** (en su propia subred `/23` delegada), Log Analytics, Key Vault, Storage Account (Azure Files), Managed Identity y su propia base de datos (`sqldb-planilla-<env>`).

```mermaid
flowchart TB
  user["Usuarios / Navegador (HTTPS)"] --> ca_web_dev & ca_web_qa & ca_web_prd
  tf["Terraform Local / CI"] -. "Key Vault Secrets Officer" .-> kv_shr

  subgraph rg["rg-planilla-westcentralus"]
    subgraph vnet["vnet-planilla-westcentralus (10.20.0.0/16 · bootstrap/)"]
      subgraph scae_dev["snet-cae-planilla-dev (10.20.0.0/23)"]
        cae_dev["cae-planilla-westcentralus-dev: web-dev + api-dev"]
      end
      subgraph scae_qa["snet-cae-planilla-qa (10.20.4.0/23)"]
        cae_qa["cae-planilla-westcentralus-qa: web-qa + api-qa"]
      end
      subgraph scae_prd["snet-cae-planilla-prd (10.20.6.0/23)"]
        cae_prd["cae-planilla-westcentralus-prd: web-prd + api-prd"]
      end
      subgraph snet_pe["snet-pe-planilla (10.20.2.0/24 · Private Endpoints)"]
        pe_sql["pe-sql-planilla (1 solo PE)"]
        pe_kv["pe-kv-planilla-<env>"]
      end
    end

    dns_sql["Private DNS: privatelink.database.windows.net (bootstrap/)"]
    dns_kv["Private DNS: privatelink.vaultcore.azure.net (bootstrap/)"]
    kv_shr["Key Vault compartido: kv-planilla-shr-xxxx (sql-admin-password)"]

    subgraph sql_srv["Azure SQL Server único: sql-planilla-westcentralus (bootstrap/)"]
      sqldb_dev[("sqldb-planilla-dev (Basic 2 GB)")]
      sqldb_qa[("sqldb-planilla-qa (Basic 2 GB)")]
      sqldb_prd[("sqldb-planilla-prd (S0 10 GB)")]
    end

    kv_env["Key Vault por entorno: kv-planilla-<env>-xxxx (RBAC)"]
    sa[("Azure Files por entorno: stplanilla<env>xxxx / share 'storage'")]
    acr["ACR Basic: acrplanillawestcentralus (bootstrap/)"]
    law["Log Analytics por entorno: law-planilla-westcentralus-<env>"]
  end

  cae_dev & cae_qa & cae_prd -- "TCP 1433 (privado)" --> pe_sql --> sql_srv
  cae_dev & cae_qa & cae_prd -. "Secretos (privado)" .-> pe_kv --> kv_env
  cae_dev & cae_qa & cae_prd -- "/data/storage (ReadWrite)" --> sa
  dns_sql -. "VNet Link" .- vnet
  dns_kv -. "VNet Link" .- vnet
  cae_dev & cae_qa & cae_prd -. "AcrPull (UAI)" .-> acr
  cae_dev & cae_qa & cae_prd -.-> law
```

## Estructura

```text
bootstrap/                      Base compartida: RG, Storage tfstate, ACR Basic, VNet 10.20.0.0/16, snet-pe, Private DNS, 1 SQL Server + PE SQL y Key Vault compartido.
modules/
  planilla_env/                 Módulo reutilizable compartido por dev, qa y prd
    main.tf                     Providers, data sources compartidos (RG, ACR, VNet, SQL, KV), UAI y AcrPull
    network.tf                  Subred /23 del CAE (snet-cae-<env>) y Private Endpoint pe-kv-<env>
    sql.tf                      Base de datos sqldb-planilla-<env> en el servidor SQL compartido
    storage.tf                  Storage Account + Azure File Share "storage" (5 GB) montado en el CAE propio
    keyvault.tf                 Key Vault (RBAC) + secretos: database-url, jwt-*, admin-password
    container_apps.tf           Log Analytics, CAE propio (Consumption), ca-planilla-web-<env> y ca-planilla-api-<env>
    variables.tf                Variables del módulo
    outputs.tf                  Salidas del módulo
envs/
  dev/ | qa/ | prd/             Wrappers mínimos por ambiente (sin duplicar recursos)
    backend.tf                  Configuración de backend remoto azurerm
    main.tf                     Provider azurerm e invocación a module "env" (../../modules/planilla_env)
    variables.tf                Variables con defaults específicos del ambiente
    outputs.tf                  Re-exporta salidas de module.env
    terraform.tfvars            Valores reales del ambiente (ignorado en git)
docker-compose.yml              Orquestación local del stack completo (SQL Server 2022, API y Frontend)
.dockerignore                   Exclusión de archivos de Terraform, estados y secretos para Docker
```

| Parámetro | `bootstrap` | `dev` | `qa` | `prd` |
|---|---|---|---|---|
| Resource Group | Crea `rg-planilla-westcentralus` | `rg-planilla-westcentralus` | `rg-planilla-westcentralus` | `rg-planilla-westcentralus` |
| State (`tfstate`) | Local (`bootstrap/terraform.tfstate`) | Remoto (`dev.tfstate`) | Remoto (`qa.tfstate`) | Remoto (`prd/terraform.tfstate`) |
| CAE & Log Analytics | — | `cae-...-dev` + `law-...-dev` propios | `cae-...-qa` + `law-...-qa` propios | `cae-...-prd` + `law-...-prd` propios |
| Red / Subred | Crea `vnet-...` (`10.20.0.0/16`) + `snet-pe` (`/24`) | `snet-cae-planilla-dev` (`10.20.0.0/23`) | `snet-cae-planilla-qa` (`10.20.4.0/23`) | `snet-cae-planilla-prd` (`10.20.6.0/23`) |
| Azure SQL Server / DB | Crea `sql-planilla-westcentralus` + `pe-sql` | `sqldb-planilla-dev` (`Basic`, `2 GB`) | `sqldb-planilla-qa` (`Basic`, `2 GB`) | `sqldb-planilla-prd` (`S0`, `10 GB`) |
| Storage / ACR | Crea Storage `tfstate` + ACR `Basic` | Azure Files `LRS`, `5 GB`, `/data/storage` | Azure Files `LRS`, `5 GB`, `/data/storage` | Azure Files `LRS`, `5 GB`, `/data/storage` |
| Réplicas `ca-planilla-api-<env>` | — | `1–1` (`:3001`, `/api/v1/health`) | `1–1` (`:3001`, `/api/v1/health`) | `1–1` (`:3001`, `/api/v1/health`) |
| Réplicas `ca-planilla-web-<env>` | — | `1–2` (`:3000`, `/login`) | `1–2` (`:3000`, `/login`) | `1–3` (`:3000`, `/login`) |
| Imagen API | — | `planilla-api-dev:v1` | `planilla-api-qa:v1` | `planilla-api-prd:v1` |
| Imagen Web | — | `planilla-web-dev:v1` (`API_URL=http://ca-planilla-api-dev`) | `planilla-web-qa:v1` (`API_URL=http://ca-planilla-api-qa`) | `planilla-web-prd:v1` (`API_URL=http://ca-planilla-api-prd`) |
| Key Vault | `kv-planilla-shr-xxxx` (`sql-admin-password`) | RBAC (`kv_public_network = true`) | RBAC (`kv_public_network = true`) | RBAC (`kv_public_network = true`) |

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

### 1. Bootstrap: base compartida (estado remoto, ACR, VNet, SQL Server y Key Vault compartido)

> **Nota sobre estado local:** `bootstrap/` crea la Storage Account del `tfstate`, por lo que su propio estado (`bootstrap/terraform.tfstate`) es **local** (ignorado en git). Respáldalo de forma segura. Copia `shared_key_vault_name` en `envs/{dev,qa,prd}/terraform.tfvars` (y como variable `SHARED_KEY_VAULT_NAME` en GitHub Actions si usas CI/CD).

```bash
cd bootstrap
terraform init
terraform apply
terraform output -raw backend_hcl
terraform output -raw shared_key_vault_name
```

Actualiza `storage_account_name` en `envs/{dev,qa,prd}/backend.tf` y `shared_key_vault_name` en `envs/{dev,qa,prd}/terraform.tfvars`.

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

### 3. Desplegar los ambientes (`envs/dev`, `envs/qa`, `envs/prd`)

> **Orden obligatorio:** `bootstrap/` debe aplicarse antes que cualquier ambiente, ya que crea la VNet, Private DNS Zones, el SQL Server único y el Key Vault compartido con `sql-admin-password`.

```bash
cd envs/dev   # o envs/qa / envs/prd
terraform init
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

- **Aislamiento de red**: cada ambiente (`dev`, `qa`, `prd`) corre en su propio CAE y su propia subred `/23` (`snet-cae-planilla-<env>`) dentro de `vnet-planilla-westcentralus`. Las APIs tienen ingress interno (`external_enabled = false`) y se comunican con Azure SQL y sus Key Vaults mediante **Private Endpoints** (`snet-pe-planilla`) y **Private DNS Zones**.
- **SQL Server**: `public_network_access_enabled = false` por defecto; solo es accesible desde la VNet.
- **Key Vault**: mantiene `kv_public_network_access_enabled = true` por defecto para que Terraform ejecutado localmente pueda crear y actualizar los secretos (`database-url`, `jwt-access-secret`, `jwt-refresh-secret`, `admin-password`, `sql-admin-password`). En tiempo de ejecución, `ca-planilla-api-dev` resuelve el Key Vault hacia su Private Endpoint usando la identidad administrada (`Key Vault Secrets User`).
- **Propagación de RBAC**: en el primer `apply`, la creación de secretos o apps puede tardar 1–2 minutos mientras se propagan los role assignments; si falla por permisos recién asignados, vuelve a ejecutar `terraform apply`.
- **Migraciones**: `docker-entrypoint.sh` ejecuta `npx prisma migrate deploy` y `node prisma/seed.js` al arrancar `ca-planilla-api-dev`, por eso `api_max_replicas` se mantiene en `1` en `dev`.
