# Despliegue en la máquina virtual (Azure)

## VM
- Ubuntu Server 24.04 LTS, `Standard_D4as_v6` (4 vCPU, 16 GB de RAM).
- Autenticación por clave SSH (usuario `azureuser`); la clave privada (.pem) va al secret `VM_SSH_KEY`.
- **Custom data**: contenido de `cloud-init.yml` (instala Docker y agrega `azureuser` al grupo docker).
- Puertos de entrada (NSG): 22 (SSH), 5144 (ms-pacientes-evaluacion), 5234 (ms-produccion-alimentos),
  8888 (Dozzle), 8500 (Consul), 15672 (RabbitMQ).

## Qué hace el Release
1. `deploy.sh`: `docker compose -f compose.prod.yml pull` y `up -d` con las imágenes del commit (`IMAGE_TAG`).
2. `monitor.sh`: estado de contenedores, `docker stats`, `GET /health` de cada servicio desde la red interna,
   servicios registrados en Consul y últimas líneas de log.

## Monitoreo
- **Dozzle**: `http://<IP>:8888` (usuario `admin`, clave = secret `DOZZLE_PASSWORD`). Logs en vivo y CPU/RAM.
- Consul UI: `http://<IP>:8500` · RabbitMQ: `http://<IP>:15672` (guest/guest).
- Manual en la VM: `bash ~/nurtricenter/monitor.sh`.
