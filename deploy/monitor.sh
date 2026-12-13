#!/usr/bin/env bash
# Monitoreo post-release: estado de contenedores, uso de recursos, health de cada
# microservicio y ultimas lineas de log. Lo ejecuta el workflow despues del deploy;
# tambien se puede correr a mano en la VM: bash ~/nurtricenter/monitor.sh
set -uo pipefail
cd "$(dirname "$0")"
export IMAGE_TAG="${IMAGE_TAG:-latest}" DOCKERHUB_USER="${DOCKERHUB_USER:-x}"
COMPOSE="docker compose -f compose.prod.yml"
RED="nurtricenter_default"

declare -A SERVICIOS=(
	[pacientes_api]="http://pacientes_api:8080/health"
	[produccion_api]="http://produccion_api:8080/health"
)

echo "=== Estado de los contenedores"
$COMPOSE ps --format 'table {{.Service}}\t{{.Status}}'

echo
echo "=== Uso de recursos"
docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}'

echo
echo "=== Health de los microservicios (reintenta hasta 3 min mientras arrancan)"
pendientes=("${!SERVICIOS[@]}")
for intento in $(seq 1 18); do
	siguientes=()
	for s in "${pendientes[@]}"; do
		if docker run --rm --network "$RED" curlimages/curl:8.11.1 -fsS --max-time 5 "${SERVICIOS[$s]}" > /dev/null 2>&1; then
			echo "  OK    $s"
		else
			siguientes+=("$s")
		fi
	done
	pendientes=("${siguientes[@]}")
	[ ${#pendientes[@]} -eq 0 ] && break
	sleep 10
done
for s in "${pendientes[@]}"; do echo "  FALLA $s"; done

echo
echo "=== Servicios registrados en Consul"
curl -fsS http://localhost:8500/v1/catalog/services 2>/dev/null || echo "(Consul no responde)"
echo

echo
echo "=== Ultimas lineas de log de cada microservicio"
for s in "${!SERVICIOS[@]}"; do
	echo "--- $s"
	$COMPOSE logs --no-color --tail 8 "$s" 2>&1 | cut -c1-220
done

if [ ${#pendientes[@]} -gt 0 ]; then
	echo
	echo "AVISO: ${#pendientes[@]} microservicio(s) sin responder /health"
	exit 1
fi
echo
echo "=== Todos los microservicios responden /health"
