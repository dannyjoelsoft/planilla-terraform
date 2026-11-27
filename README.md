# planilla-terraform

Infraestructura de **Planilla Web** en Azure, definida con Terraform.

| Repo | Descripción |
|------|-------------|
| [planilla-web](https://github.com/djfernandez/planilla-web) | Paraguas: visión general y `docker-compose` local |
| [planilla-backend](https://github.com/djfernandez/planilla-backend) | API NestJS (imagen `planilla-api`) |
| [planilla-frontend](https://github.com/djfernandez/planilla-frontend) | Next.js (imagen `planilla-web`) |
| [planilla-docs](https://github.com/djfernandez/planilla-docs) | Arquitectura (incluye el diagrama de despliegue en Azure) |
| **planilla-terraform** | Este repo |

## Arquitectura

```mermaid
flowchart TB
  user["Usuarios"] -- HTTPS --> web
  subgraph rg["rg-planilla-ENV"]
    subgraph vnet["VNet (10.20.0.0/16 dev, 10.30.0.0/16 prod)"]
      subgraph cae["Container Apps Environment (snet-aca /23)"]
        web["planilla-web: ingress externo :3000"]
        api["planilla-api: ingress interno :3001"]
      end
    end
    sql[("Azure SQL Database (Basic dev / S0 prod)")]
    acr["ACR"]
    kv["Key Vault"]
    sa[("Storage: Azure Files 'storage'")]
    law["Log Analytics"]
  end
  web -- "http://planilla-api" --> api
  api --> sql
  api -- "/data/storage" --> sa
  api -. secretos .-> kv
  web & api -. pull .-> acr
  cae -.-> law
```

## Estructura

```text
bootstrap/            Estado remoto (RG + Storage Account + container tfstate). Se aplica una vez.
modules/
  network/            VNet y subred delegada para ACA
  registry/           Azure Container Registry
  database/           Azure SQL Server + Database "planilla" y contraseña generada
  storage/            Storage Account + file share para STORAGE_ROOT
  keyvault/           Key Vault (RBAC) + secretos: DATABASE-URL, JWT-*, ADMIN-PASSWORD
  container_apps/     Log Analytics, entorno, identidad administrada, apps planilla-web y planilla-api
envs/
  dev/                Basic, LRS, escala a 0
  prod/               S0, ZRS, mínimo 1 réplica, purge protection
docker-compose.yml    Orquestación local del stack completo (SQL Server 2022, API y Frontend)
.dockerignore         Exclusión de archivos de Terraform, estados y secretos para Docker
```

| Parámetro | dev | prod |
|-----------|-----|------|
| VNet | 10.20.0.0/16 | 10.30.0.0/16 |
| Azure SQL Database | `Basic` (5 DTUs, 2 GB) | `S0` (10 DTUs, 250 GB) |
| Storage | LRS | ZRS |
| Réplicas api/web | 0–1 | 1–3 |
| Purge protection en Key Vault | no | sí |

## Entorno local con Docker Compose

Para validar la aplicación localmente antes de desplegar en Azure (o para desarrollo sin conexión a la nube), puedes levantar toda la arquitectura con `docker-compose.yml`:

```bash
# Levantar SQL Server 2022, backend y frontend en segundo plano
docker-compose up -d --build

# Ver logs de los servicios
docker-compose logs -f

# Detener los contenedores y conservar datos en volúmenes
docker-compose down
```

- **Frontend**: http://localhost:3000
- **API Backend**: http://localhost:3001/api/health
- **SQL Server 2022**: `localhost:1433` (usuario: `sa`, contraseña: `YourPassword123!`)
- **Archivos**: Montados en el volumen `storage_data` en `/data/storage`.

## Requisitos

- Terraform >= 1.9 (`.terraform-version`)
- Azure CLI con `az login`. La cuenta necesita el rol **Owner**, o **Contributor + User Access Administrator**, porque Terraform crea role assignments
- Docker, para construir y subir las imágenes

## Despliegue paso a paso

### 1. Estado remoto (una sola vez)

```bash
cd bootstrap
terraform init
terraform apply -var subscription_id=<SUB_ID>
terraform output -raw backend_hcl
```

### 2. Configurar el entorno

```bash
cd envs/dev
cp backend.hcl.example backend.hcl          # pega los valores del paso 1
cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config=backend.hcl
```

### 3. Crear el ACR y subir las imágenes

Las Container Apps necesitan que las imágenes ya existan, así que primero se crea solo el registro:

```bash
terraform apply -target=module.registry
ACR=$(terraform output -raw acr_name)
az acr login --name $ACR

# desde planilla-backend
docker build -t $ACR.azurecr.io/planilla-api:v1 .
docker push $ACR.azurecr.io/planilla-api:v1

# desde planilla-frontend (API_URL es build-arg: Next.js resuelve los rewrites en build)
docker build --build-arg API_URL=http://planilla-api -t $ACR.azurecr.io/planilla-web:v1 .
docker push $ACR.azurecr.io/planilla-web:v1

# O alternativamente, construyendo ambas imágenes desde planilla-terraform con docker-compose:
# docker-compose build
# docker tag planilla-api $ACR.azurecr.io/planilla-api:v1
# docker tag planilla-web $ACR.azurecr.io/planilla-web:v1
# docker push $ACR.azurecr.io/planilla-api:v1
# docker push $ACR.azurecr.io/planilla-web:v1
```

### 4. Desplegar todo

```bash
terraform apply
terraform output web_url
terraform output -raw admin_password    # clave del admin inicial
```

### Nuevas versiones

Construye y sube las imágenes con un tag nuevo, cambia `api_image_tag` / `web_image_tag` en `terraform.tfvars` y ejecuta `terraform apply`. Container Apps crea una revisión nueva.

## Seguridad

- Los secretos (JWT, contraseña de BD y del admin) se **generan** con `random_password` y se guardan en Key Vault. Las apps los leen con una identidad administrada (`Key Vault Secrets User`), sin claves en el código.
- **El estado de Terraform contiene esos secretos.** El backend remoto es privado y tiene versionado. No lo compartas ni lo subas a git; `.gitignore` excluye `*.tfstate` y `*.tfvars`.
- Azure SQL Server tiene TLS 1.2 forzado y permite acceso a servicios de Azure (`AllowAllWindowsAzureIps`). La API solo acepta tráfico del entorno de Container Apps.
- El ACR no usa usuario admin; el pull se hace con `AcrPull` sobre la identidad administrada.

## Notas y mejoras pendientes

- **Propagación de RBAC**: en el primer `apply`, la creación de secretos o apps puede fallar si los role assignments todavía no se propagaron (tarda 1–2 minutos). Basta con volver a ejecutar `terraform apply`.
- **Migraciones**: `docker-entrypoint.sh` del backend ejecuta `prisma migrate deploy` y el seed en cada arranque. Con varias réplicas conviene moverlo a un **Container Apps Job** que corra antes del despliegue.
- **Azure Files** usa la clave de la Storage Account (requisito de Container Apps). Se puede restringir con private endpoint en una fase posterior.
- **CI/CD**: queda pendiente agregar GitHub Actions para build/push al ACR y `terraform plan`/`apply` con OIDC.
- **Costo**: dev cuesta unos USD 15–25 al mes (Azure SQL Basic + ACR Basic + Storage + Log Analytics; las apps escalan a 0). Es una estimación: confírmala con la [calculadora de precios de Azure](https://azure.microsoft.com/pricing/calculator/).
