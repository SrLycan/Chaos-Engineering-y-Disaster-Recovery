// =========================================================
// FinFlow Dashboard - Manejo de Contingencia
// - Si el Gateway responde 502 (backend/DB caídos), reintenta
//   automáticamente cada 800ms en segundo plano.
// - Banner amarillo mientras reintenta, verde al recuperarse.
// =========================================================

const API_URL = '/api/transacciones';
const RETRY_MS = 800;

const banner = document.getElementById('banner');
const countEl = document.getElementById('count');
const tbody = document.getElementById('tabla-body');

let isDegraded = false;
let retryTimer = null;

function showBanner(state) {
  banner.classList.remove('hidden', 'warn', 'ok');
  if (state === 'warn') {
    banner.textContent = 'Sincronizando conexión con el Centro Cultural...';
    banner.classList.add('warn');
  } else if (state === 'ok') {
    banner.textContent = 'Conexión restablecida. Todo en orden ✅';
    banner.classList.add('ok');
    // Ocultar el banner verde después de unos segundos
    setTimeout(() => banner.classList.add('hidden'), 4000);
  }
}

function renderRows(rows) {
  tbody.innerHTML = '';
  rows.forEach((tx) => {
    const tr = document.createElement('tr');
    tr.innerHTML = `
      <td>${tx.id}</td>
      <td>${tx.cliente}</td>
      <td>$${Number(tx.monto).toFixed(2)}</td>
      <td>${tx.tipo}</td>
      <td>${tx.estado}</td>
      <td>${new Date(tx.creado_en).toLocaleString()}</td>
    `;
    tbody.appendChild(tr);
  });
  countEl.textContent = rows.length;
}

async function loadData() {
  try {
    const res = await fetch(API_URL, { cache: 'no-store' });

    if (res.status === 502 || res.status === 503) {
      throw new Error(`Gateway respondió ${res.status}`);
    }
    if (!res.ok) {
      throw new Error(`HTTP ${res.status}`);
    }

    const json = await res.json();
    renderRows(json.data || []);

    if (isDegraded) {
      isDegraded = false;
      clearInterval(retryTimer);
      retryTimer = null;
      showBanner('ok');
    }
  } catch (err) {
    if (!isDegraded) {
      isDegraded = true;
      showBanner('warn');
      // Reintento automático en segundo plano cada 800ms
      retryTimer = setInterval(loadData, RETRY_MS);
    }
    console.warn('[FinFlow] Reintentando conexión:', err.message);
  }
}

// Primera carga + refresco periódico normal (cuando todo está sano)
loadData();
setInterval(() => {
  if (!isDegraded) loadData();
}, 5000);
