
'use strict';

const path = require('node:path');
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

const [mayor, menor] = process.versions.node.split('.').map(Number);
if (mayor < 22 || (mayor === 22 && menor < 5)) {
  console.error(`Se requiere Node.js 22.5 o superior (versión actual: ${process.versions.node}).`);
  process.exit(1);
}

const { abrir } = require('./db');
const { crearApp } = require('./app');

const PUERTO = Number(process.env.PORT || 8080);
const RUTA_DB = process.env.DB_PATH || path.join(__dirname, '..', 'data', 'huellacero.db');
const LATENCIA = Number(process.env.SIMULAR_LATENCIA_MS || 0);
const PROYECTO_FIREBASE = process.env.FIREBASE_PROJECT_ID || 'huellacero-food';

initializeApp({
  credential: applicationDefault(),
  projectId: PROYECTO_FIREBASE,
});

const verificarToken = (token) => getAuth().verifyIdToken(token);

require('node:fs').mkdirSync(path.dirname(RUTA_DB), { recursive: true });
const db = abrir(RUTA_DB);
const app = crearApp(db, {
  latenciaMs: LATENCIA,
  verificarToken,
});

const servidor = app.listen(PUERTO, '0.0.0.0', () => {
  console.log(`HuellaCero API escuchando en http://localhost:${PUERTO}/api/v1`);
  console.log(`Desde el emulador de Android: http://10.0.2.2:${PUERTO}/api/v1`);
  console.log('Base de datos: ' + RUTA_DB);
});

function cerrar() {
  servidor.close(() => {
    db.close();
    process.exit(0);
  });
}

process.on('SIGINT', cerrar);
process.on('SIGTERM', cerrar);
