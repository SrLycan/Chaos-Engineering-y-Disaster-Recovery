#!/bin/bash
# Verificación rápida de la línea base (Captura 2)
set -e
DB_USER="${DB_USER:-finflow_user}"
DB_NAME="${DB_NAME:-finflow}"
DB_PASSWORD="${DB_PASSWORD:-finflow_pass}"

docker exec -e PGPASSWORD="$DB_PASSWORD" finflow_db \
  psql -U "$DB_USER" -d "$DB_NAME" -c "SELECT * FROM finflow_transacciones ORDER BY id;"

echo ""
docker exec -e PGPASSWORD="$DB_PASSWORD" finflow_db \
  psql -U "$DB_USER" -d "$DB_NAME" -c "SELECT COUNT(*) FROM finflow_transacciones;"
