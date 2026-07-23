#!/bin/bash
# =========================================================
# Chaos Monkey - FinFlow
# Mata aleatoriamente uno de los 3 contenedores de la Startup
# con SIGKILL cada 3 minutos, y audita cada evento.
#
# Uso (en segundo plano, en la raíz del servidor AWS):
#   chmod +x chaos_monkey.sh
#   nohup ./chaos_monkey.sh > /dev/null 2>&1 &
# =========================================================

CONTAINERS=("finflow_db" "finflow_backend" "finflow_gateway")
INTERVAL=180   # 3 minutos
LOG_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/chaos_audit.log"

echo "[$(date -Iseconds)] Chaos Monkey iniciado. PID=$$ | Intervalo=${INTERVAL}s" >> "$LOG_FILE"

while true; do
  sleep "$INTERVAL"

  TARGET=${CONTAINERS[$RANDOM % ${#CONTAINERS[@]}]}
  TS_DEATH=$(date -Iseconds)

  if docker kill -s SIGKILL "$TARGET" >/dev/null 2>&1; then
    echo "[$TS_DEATH] CHAOS EVENT -> Contenedor '$TARGET' asesinado con SIGKILL (exit code esperado 137)" >> "$LOG_FILE"
  else
    echo "[$TS_DEATH] CHAOS EVENT -> Fallo al intentar matar '$TARGET' (¿ya estaba caído?)" >> "$LOG_FILE"
  fi
done
