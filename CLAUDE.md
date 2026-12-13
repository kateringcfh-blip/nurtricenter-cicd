# CLAUDE.md — NUR-TRICENTER CI/CD (microservicios de Katering)

Contexto para asistentes de IA. El ciclo CI/CD de este repositorio se implementó con apoyo de Claude.

## Estructura
- 2 microservicios .NET 8 en `katering/` (ver README.md). Cada uno conserva su README,
  docker-compose.yml (desarrollo local), Dockerfile y su `.sln`.
- `scripts/servicios.json`: fuente única de servicios y proyectos de tests unitarios para los hooks.
- `deploy/`: stack de producción (`compose.prod.yml`), `deploy.sh`, `monitor.sh`, `cloud-init.yml`.

## Reglas
- No hacer commit directo a `main`/`develop`: rama `feature/*` + Pull Request.
- No omitir hooks (`--no-verify`). El pre-commit formatea y corre unit tests de los servicios tocados.
- Tests unitarios: proyectos `*.Tests`. Los de integración y contrato (Pact) necesitan
  infraestructura y no corren en CI.
- Imágenes: `<DOCKERHUB_USERNAME>/nurtricenter-<servicio>:<sha7>`; el compose de producción usa `IMAGE_TAG`.
- Cambios de puertos/variables de un servicio: actualizar su docker-compose.yml **y** `deploy/compose.prod.yml`.

## Workflows
- `build.yml` (pull_request: opened/synchronize/reopened/review_requested): matriz por microservicio, SonarCloud con coverage.
- `release.yml` (push a main): job `compilacion` → job `release` (Docker Hub → SSH → deploy.sh → monitor.sh).

## Secrets requeridos
`SONAR_TOKEN`, `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `VM_HOST`, `VM_USER`, `VM_SSH_KEY`, `DOZZLE_PASSWORD`.
Variables opcionales: `SONAR_ORG`, `SONAR_PROJECT_KEY`.
