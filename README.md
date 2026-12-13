# NUR-TRICENTER — Ciclo CI/CD de los microservicios de Katering (Proyecto Final, Módulo 6)

Autora: **Katering Cristal Flores Hilari**. Microservicios del proyecto NUR-TRICENTER a mi cargo:

| Servicio | Carpeta | Stack |
|---|---|---|
| ms-pacientes-evaluacion | `katering/ms-pacientes-evaluacion` | .NET 8 (Clean Architecture + DDD) + SQL Server |
| ms-produccion-alimentos | `katering/ms-produccion-alimentos` | .NET 8 (Clean Architecture + DDD) + SQL Server |

Infraestructura compartida del sistema: Consul (service discovery) y RabbitMQ (broker de eventos).
El repositorio está preparado para que el resto de microservicios del grupo se agreguen (ver
`scripts/servicios.json` y las matrices de los workflows).

## 1. Antes del commit — Husky + lint-staged (`.husky/pre-commit`)
1. **Formateo** (`lint-staged.config.js`): `dotnet format whitespace` sobre los `.cs` en stage.
   Lo corregido vuelve al commit automáticamente.
2. **Tests unitarios** (`scripts/pre-commit-tests.js`): ejecuta los unit tests **solo de los
   microservicios con cambios en stage**. Si alguno falla, el commit se cancela.

Activación tras clonar: `npm install` (el script `prepare` configura Husky).

## 2. Después del commit — Build (CI) `.github/workflows/build.yml`
Se ejecuta **solo al abrir/actualizar un Pull Request hacia `main` o `develop`, o al solicitar un review**:
- Compilación + tests unitarios de cada microservicio (matriz).
- **SonarCloud**: análisis del código con **reporte de code coverage** (OpenCover de coverlet).

## 3. Release (CD) `.github/workflows/release.yml`
Se ejecuta **solo con un push a `main`** (merge de un PR). Dos jobs:
1. **compilacion**: compila y corre los tests unitarios.
2. **release**: construye las imágenes Docker → Docker Hub (`kcristalfh/nurtricenter-<servicio>:<sha>`) →
   **SSH** a la máquina virtual en **Azure** → `deploy/deploy.sh` (`docker compose pull` + `up -d`) →
   `deploy/monitor.sh` (**monitoreo**: estado de contenedores, CPU/RAM, `/health` de cada servicio,
   servicios registrados en Consul y últimos logs).

Monitoreo continuo en la VM: **Dozzle** (`http://<IP-VM>:8888`, con login) — logs en vivo y consumo
de cada contenedor.

## 4. Ramas
- `main` y `develop` **bloqueadas para commit directo** (ruleset de GitHub: requiere Pull Request).
- Flujo: `feature/*` → PR a `develop` (corre Build) → PR `develop` → `main` (corre Build) → merge (corre Release).

Detalle de la VM, secrets y despliegue: [`deploy/README.md`](deploy/README.md).
