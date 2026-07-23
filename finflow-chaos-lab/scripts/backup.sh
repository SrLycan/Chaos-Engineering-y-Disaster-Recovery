#!/bin/bash
# =========================================================
# FinFlow - Backup lógico comprimido
# Uso (desde el host, con docker compose arriba):
#   ./scripts/backup.sh
# =========================================================
set -e

DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-finflow_user}"
DB_NAME="${DB_NAME:-finflow}"
DB_PASSWORD="${DB_PASSWORD:-finflow_pass}"

BACKUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/backups"
mkdir -p "$BACKUP_DIR"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
FILE="$BACKUP_DIR/finflow_backup_secure.sql.gz"

echo ">> Generando backup comprimido en: $FILE"

# Se ejecuta contra el contenedor finflow_db directamente (funciona
# tanto si el script corre en el host como dentro de un contenedor
# con acceso al docker.sock, o simplemente usando psql/pg_dump local).
if command -v docker >/dev/null 2>&1 && docker ps --format '{{.Names}}' | grep -q finflow_db; then
  docker exec -e PGPASSWORD="$DB_PASSWORD" finflow_db \
    pg_dump -U "$DB_USER" -d "$DB_NAME" | gzip > "$FILE"
else
  PGPASSWORD="$DB_PASSWORD" pg_dump -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" | gzip > "$FILE"
fi

echo ">> Backup completado. Detalle:"
ls -lh "$BACKUP_DIR"
