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
      pg[("PostgreSQL Flexible 16 (snet-pg, sin acceso público)")]
    end
    acr["ACR"]
    kv["Key Vault"]
    sa[("Storage: Azure Files 'storage'")]
    law["Log Analytics"]
  end
  web -- "http://planilla-api" --> api
  api --> pg
  api -- "/data/storage" --> sa
  api -. secretos .-> kv
  web & api -. pull .-> acr
  cae -.-> law
```

## Estructura

```text
bootstrap/            Estado remoto (RG + Storage Account + container tfstate). Se aplica una vez.
modules/
  network/            VNet, subnets delegadas (ACA y PostgreSQL) y DNS privado
  registry/           Azure Container Registry
  database/           PostgreSQL Flexible Server + base "planilla" y contraseña generada
  storage/            Storage Account + file share para STORAGE_ROOT
  keyvault/           Key Vault (RBAC) + secretos: DATABASE-URL, JWT-*, ADMIN-PASSWORD
  container_apps/     Log Analytics, entorno, identidad administrada, apps planilla-web y planilla-api
envs/
  dev/                B1ms, LRS, escala a 0
  prod/               GP D2ds_v5, ZRS, mínimo 1 réplica, purge protection
```

| Parámetro | dev | prod |
|-----------|-----|------|
| VNet | 10.20.0.0/16 | 10.30.0.0/16 |
| PostgreSQL | `B_Standard_B1ms`, backups de 7 días | `GP_Standard_D2ds_v5`, backups de 14 días |
| Storage | LRS | ZRS |
| Réplicas api/web | 0–1 | 1–3 |
| Purge protection en Key Vault | no | sí |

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
- PostgreSQL no tiene acceso público y la API solo acepta tráfico del entorno de Container Apps.
- El ACR no usa usuario admin; el pull se hace con `AcrPull` sobre la identidad administrada.

## Notas y mejoras pendientes

- **Propagación de RBAC**: en el primer `apply`, la creación de secretos o apps puede fallar si los role assignments todavía no se propagaron (tarda 1–2 minutos). Basta con volver a ejecutar `terraform apply`.
- **Migraciones**: `docker-entrypoint.sh` del backend ejecuta `prisma migrate deploy` y el seed en cada arranque. Con varias réplicas conviene moverlo a un **Container Apps Job** que corra antes del despliegue.
- **Azure Files** usa la clave de la Storage Account (requisito de Container Apps). Se puede restringir con private endpoint en una fase posterior.
- **CI/CD**: queda pendiente agregar GitHub Actions para build/push al ACR y `terraform plan`/`apply` con OIDC.
- **Costo**: dev cuesta unos USD 25–40 al mes (PostgreSQL B1ms + ACR Basic + Storage + Log Analytics; las apps escalan a 0). Es una estimación: confírmala con la [calculadora de precios de Azure](https://azure.microsoft.com/pricing/calculator/).
