const express = require('express');
const cors = require('cors');
const { Pool } = require('pg');

const app = express();
app.use(cors());
app.use(express.json());

const PORT = process.env.PORT || 4000;

// ---------------------------------------------------------------
// Pool de conexión resiliente. No se cae si Postgres aún no está
// listo: cada query intenta reconectar bajo demanda.
// ---------------------------------------------------------------
const pool = new Pool({
  host: process.env.DB_HOST || 'db',
  port: process.env.DB_PORT || 5432,
  user: process.env.DB_USER || 'finflow_user',
  password: process.env.DB_PASSWORD || 'finflow_pass',
  database: process.env.DB_NAME || 'finflow',
  max: 10,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,
});

pool.on('error', (err) => {
  // Evita que un crash de conexión (SIGKILL a Postgres) tumbe el proceso Node
  console.error('[POOL] Error inesperado en cliente idle:', err.message);
});

// Log de auditoría simple en memoria + consola (stdout -> docker logs)
function auditLog(msg) {
  const line = `[${new Date().toISOString()}] ${msg}`;
  console.log(line);
}

// ---------------------------------------------------------------
// Healthcheck: usado por Nginx / Docker para saber si el backend
// puede hablar con la base de datos.
// ---------------------------------------------------------------
app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.status(200).json({ status: 'ok', db: 'up' });
  } catch (err) {
    auditLog(`HEALTHCHECK FAIL: ${err.message}`);
    res.status(503).json({ status: 'degraded', db: 'down', error: err.message });
  }
});

// ---------------------------------------------------------------
// Listar transacciones
// ---------------------------------------------------------------
app.get('/api/transacciones', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM finflow_transacciones ORDER BY id ASC'
    );
    res.json({ count: result.rowCount, data: result.rows });
  } catch (err) {
    auditLog(`ERROR GET /api/transacciones: ${err.message}`);
    // 502 explícito para que el frontend dispare su lógica de re-intento
    res.status(502).json({ error: 'Base de datos no disponible', detail: err.message });
  }
});

// ---------------------------------------------------------------
// Crear transacción (estado inicial in_review)
// ---------------------------------------------------------------
app.post('/api/transacciones', async (req, res) => {
  const { cliente, monto, tipo } = req.body;
  if (!cliente || !monto || !tipo) {
    return res.status(400).json({ error: 'cliente, monto y tipo son requeridos' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO finflow_transacciones (cliente, monto, tipo, estado)
       VALUES ($1, $2, $3, 'in_review') RETURNING *`,
      [cliente, monto, tipo]
    );
    auditLog(`NUEVA TRANSACCION creada id=${result.rows[0].id}`);
    res.status(201).json(result.rows[0]);
  } catch (err) {
    auditLog(`ERROR POST /api/transacciones: ${err.message}`);
    res.status(502).json({ error: 'Base de datos no disponible', detail: err.message });
  }
});

// ---------------------------------------------------------------
// Disparar backup lógico (pg_dump | gzip) desde el propio backend
// ---------------------------------------------------------------
const { exec } = require('child_process');
app.post('/api/backup', (req, res) => {
  const cmd = `bash /scripts/backup.sh`;
  exec(cmd, (error, stdout, stderr) => {
    if (error) {
      auditLog(`ERROR BACKUP: ${error.message}`);
      return res.status(500).json({ error: error.message, stderr });
    }
    auditLog('BACKUP ejecutado correctamente');
    res.json({ status: 'ok', stdout });
  });
});

app.listen(PORT, () => {
  auditLog(`FinFlow backend escuchando en puerto ${PORT}`);
});
