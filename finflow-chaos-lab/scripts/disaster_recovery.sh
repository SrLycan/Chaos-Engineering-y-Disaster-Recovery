#!/bin/bash
# =========================================================
# FinFlow - Simulación de Desastre (pérdida física de datos)
# Ejecuta esto DESPUÉS de haber corrido backup.sh al menos una vez.
# =========================================================
set -e

DB_USER="${DB_USER:-finflow_user}"
DB_NAME="${DB_NAME:-finflow}"
DB_PASSWORD="${DB_PASSWORD:-finflow_pass}"

echo ">> Simulando corrupción física / pérdida total de la tabla transaccional..."
docker exec -e PGPASSWORD="$DB_PASSWORD" finflow_db \
  psql -U "$DB_USER" -d "$DB_NAME" -c "DROP TABLE IF EXISTS finflow_transacciones;"

echo ">> Confirmando el desastre (se espera el error 'relation does not exist'):"
set +e
docker exec -e PGPASSWORD="$DB_PASSWORD" finflow_db \
  psql -U "$DB_USER" -d "$DB_NAME" -c "SELECT * FROM finflow_transacciones;"
set -e

echo ""
echo ">> Desastre confirmado. Ahora ejecuta:  ./scripts/restore.sh"
echo ">> Cronometra desde este punto para tu cálculo de RTO de recuperación."
