# FinFlow — Chaos Engineering & Disaster Recovery (Práctica 15)

Stack: **Postgres (bd) + Node/Express (back) + Dashboard estático (front) + Nginx (gateway)**,
orquestados con Docker Compose, con auto-reparación (`restart: unless-stopped`),
healthchecks (`pg_isready`), backups gzip, chaos monkey (SIGKILL) y recuperación de desastres.

## 0. Estructura de carpetas / estrategia de Git

```
finflow-chaos-lab/
├── bd/            -> branch "bd"      (init.sql de Postgres)
├── back/          -> branch "back"    (API Node/Express)
├── front/         -> branch "front"   (Dashboard)
├── gateway/       -> Nginx (reverse proxy, va junto con la rama que prefieras, ej. "back")
├── scripts/       -> backup.sh, restore.sh, chaos_monkey.sh, disaster_recovery.sh, verify.sh
└── docker-compose.yml
```

Sugerencia de flujo para subir cada carpeta como branch y luego consolidar:

```bash
git init
git add bd/            && git commit -m "bd: init.sql con 15 registros"
git checkout -b bd      && git push origin bd

git checkout main
git add back/           && git commit -m "back: API resiliente FinFlow"
git checkout -b back    && git push origin back

git checkout main
git add front/          && git commit -m "front: dashboard con reintentos"
git checkout -b front   && git push origin front

# Consolidación final en main
git checkout main
git merge bd
git merge back
git merge front
git add gateway/ scripts/ docker-compose.yml README.md .gitignore
git commit -m "chore: docker-compose + scripts + gateway"
git push origin main
```

## 1. Provisionamiento en AWS (EC2 Ubuntu)

```bash
# Instalar Docker de forma nativa
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Hardening: permitir docker sin sudo
sudo usermod -aG docker $USER
newgrp docker   # o cierra sesión SSH y vuelve a entrar

# Instalar plugin docker compose (si no viene incluido)
sudo apt-get update && sudo apt-get install -y docker-compose-plugin
```

### 🟢 CAPTURA 1 — Docker sin sudo
```bash
docker version
```
Debe mostrarse la salida completa (Client y Server) **sin pedir contraseña**, con el prompt
visible tipo `ubuntu@ip-172-xx-xx-xx:~$`.

## 2. Levantar la infraestructura

```bash
git clone <tu-repo>
cd finflow-chaos-lab
docker compose up -d --build
docker compose ps     # todos "healthy"
```

## 3. Población y Backup

Postgres se puebla solo al primer arranque (`init.sql` vía `docker-entrypoint-initdb.d`).

### 🔵 CAPTURA 2 — 15 registros + backup gzip
```bash
./scripts/verify.sh          # muestra la tabla con los 15 registros
./scripts/backup.sh          # genera backups/finflow_backup_secure.sql.gz
ls -lh backups/
```
Verifica que `finflow_backup_secure.sql.gz` pesa más de 0 bytes.

## 4. Caos SIGKILL y cálculo de RTO

```bash
chmod +x scripts/chaos_monkey.sh
nohup ./scripts/chaos_monkey.sh > /dev/null 2>&1 &

# Monitor de logs unificado (deja esto abierto en tu terminal)
docker compose logs -f
```

### 💥 CAPTURA 3 — Logs de muerte + reconexión + RTO
En otra terminal puedes forzar el evento inmediatamente para no esperar los 3 minutos:
```bash
docker kill -s SIGKILL finflow_db
```
En el monitor de `docker compose logs -f` busca:
- `finflow_db exited with code 137` → **t_death**
- La siguiente línea donde el backend vuelve a responder `healthy` /
  Postgres imprime `database system is ready to accept connections` → **t_ready**

Cálculo:
```
RTO = t_ready - t_death
```
Ejemplo real de referencia (ajusta con tus timestamps reales):
```
t_death  = 14:22:10
t_ready  = 14:22:13
RTO      = 3s   ✅ (< 5s exigido por la rúbrica, gracias a restart: unless-stopped + healthcheck)
```

También puedes revisar `chaos_audit.log` en la raíz del proyecto para ver cada evento
disparado por el Chaos Monkey.

## 5. Desastre de pérdida física y restauración

### 🔥 CAPTURA 4 — Pérdida total + restauración

Paso 1 — Simular el desastre:
```bash
./scripts/disaster_recovery.sh
```
Esto elimina la tabla transaccional y muestra el error esperado
(`relation "finflow_transacciones" does not exist`).

Paso 2 — Restaurar desde el backup gzip (cronometra este paso):
```bash
time ./scripts/restore.sh
```
La salida final debe certificar `registros_restaurados = 15`.

Debe completarse en **menos de 3 minutos** (con un backup de este tamaño toma segundos).

## 6. Notas de resiliencia implementadas

- `restart: unless-stopped` en los 4 servicios → auto-reparación ante SIGKILL.
- Healthcheck `pg_isready` en `db` + `depends_on: condition: service_healthy` en `backend`
  → el backend no arranca contra una base de datos que aún no está lista.
- El dashboard (`front/app.js`) detecta `502`/`503` del gateway y reintenta cada 800ms
  en segundo plano, mostrando un banner amarillo ("Sincronizando conexión con el Centro
  Cultural...") hasta reconectar, momento en el que cambia a verde.
- El estado `in_review` se refleja en la columna `estado` de `finflow_transacciones`
  (por defecto al insertar una transacción nueva vía `POST /api/transacciones`).

## 7. Comandos de limpieza

```bash
docker compose down          # detener todo (conserva el volumen de datos)
docker compose down -v       # detener y borrar también el volumen (reset total)
pkill -f chaos_monkey.sh     # detener el Chaos Monkey en background
```
