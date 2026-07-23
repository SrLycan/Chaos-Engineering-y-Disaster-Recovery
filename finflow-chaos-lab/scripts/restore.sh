#!/bin/bash
# =========================================================
# FinFlow - Restauración de Desastre (RTO < 3 min)
# Uso:
#   ./scripts/restore.sh
# =========================================================
set -e

DB_USER="${DB_USER:-finflow_user}"
DB_NAME="${DB_NAME:-finflow}"
DB_PASSWORD="${DB_PASSWORD:-finflow_pass}"

BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"
FILE="$BACKUP_DIR/finflow_backup_secure.sql.gz"

if [ ! -f "$FILE" ]; then
  echo "!! No existe $FILE. Ejecuta primero backup.sh"
  exit 1
fi

echo ">> [$(date +"%H:%M:%S")] Iniciando restauración desde $FILE ..."

gunzip -c "$FILE" | docker exec -i -e PGPASSWORD="$DB_PASSWORD" finflow_db \
  psql -U "$DB_USER" -d "$DB_NAME"

echo ">> [$(date +"%H:%M:%S")] Restauración completada."
echo ">> Verificando conteo de registros restaurados:"

docker exec -e PGPASSWORD="$DB_PASSWORD" finflow_db \
  psql -U "$DB_USER" -d "$DB_NAME" -c "SELECT COUNT(*) AS registros_restaurados FROM finflow_transacciones;"
