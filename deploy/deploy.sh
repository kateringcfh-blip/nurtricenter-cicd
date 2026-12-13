#!/usr/bin/env bash
# Release en la maquina virtual (microservicios de Katering): lo ejecuta el workflow "Release (CD)" por SSH.
# Descarga de Docker Hub las imagenes del commit (IMAGE_TAG) y relanza el sistema con docker compose.
# Uso: IMAGE_TAG=<sha corto> DOCKERHUB_USER=<usuario> [DOZZLE_PASSWORD=<clave>] bash deploy.sh
set -euo pipefail

cd "$(dirname "$0")"
: "${IMAGE_TAG:?Falta IMAGE_TAG}"
: "${DOCKERHUB_USER:?Falta DOCKERHUB_USER}"
export IMAGE_TAG DOCKERHUB_USER
COMPOSE="docker compose -f compose.prod.yml"

echo "=== [$(date '+%Y-%m-%d %H:%M:%S')] Release ${IMAGE_TAG} en $(hostname)"

# Login del visor de logs (Dozzle): usuario "admin" con la clave del secret DOZZLE_PASSWORD.
# El hash bcrypt se genera con htpasswd (imagen httpd) y se regenera en cada release.
mkdir -p dozzle
export DOZZLE_AUTH_PROVIDER=none
if [ -n "${DOZZLE_PASSWORD:-}" ]; then
	HASH=$(docker run --rm httpd:2.4-alpine htpasswd -nbB admin "$DOZZLE_PASSWORD" | cut -d: -f2 | tr -d '\r\n' | sed 's/^\$2y\$/$2a$/')
	if [ -n "$HASH" ]; then
		cat > dozzle/users.yml <<YAML
users:
  admin:
    email: admin@nurtricenter.local
    name: Admin
    password: "$HASH"
YAML
		export DOZZLE_AUTH_PROVIDER=simple
		echo "=== Dozzle con login (usuario admin)"
	fi
fi
[ "$DOZZLE_AUTH_PROVIDER" = "simple" ] || echo "=== AVISO: Dozzle sin login (falta el secret DOZZLE_PASSWORD)"

echo "=== 1/3 Descargando imagenes de Docker Hub"
$COMPOSE pull --quiet

echo "=== 2/3 Levantando el sistema"
$COMPOSE up -d --remove-orphans

echo "=== 3/3 Esperando a los microservicios (GET /health)"
for i in $(seq 1 36); do
	if curl -fsS http://localhost:5144/health > /dev/null 2>&1 && curl -fsS http://localhost:5234/health > /dev/null 2>&1; then
		echo "ms-pacientes-evaluacion y ms-produccion-alimentos en linea"
		docker image prune -f > /dev/null
		exit 0
	fi
	sleep 5
done
echo "ERROR: los microservicios no respondieron a tiempo"
$COMPOSE logs --tail 50 pacientes_api produccion_api
exit 1
