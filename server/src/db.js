'use strict';

const { DatabaseSync } = require('node:sqlite');

const ESQUEMA = `
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS locales (
  id          INTEGER PRIMARY KEY,
  nombre      TEXT NOT NULL,
  direccion   TEXT NOT NULL,
  horario     TEXT NOT NULL,
  categoria   TEXT NOT NULL,
  latitud     REAL NOT NULL,
  longitud    REAL NOT NULL
);

CREATE TABLE IF NOT EXISTS productos (
  id                     INTEGER PRIMARY KEY AUTOINCREMENT,
  localId                INTEGER NOT NULL REFERENCES locales(id),
  nombre                 TEXT NOT NULL,
  descripcion            TEXT NOT NULL DEFAULT '',
  categoria              TEXT NOT NULL,
  dieta                  TEXT NOT NULL,
  precioOriginalCentimos INTEGER NOT NULL CHECK (precioOriginalCentimos > 0),
  precioFinalCentimos    INTEGER NOT NULL CHECK (precioFinalCentimos > 0),
  stock                  INTEGER NOT NULL CHECK (stock >= 0),
  pesoGramos             INTEGER NOT NULL CHECK (pesoGramos > 0),
  activo                 INTEGER NOT NULL DEFAULT 1,
  creadoEn               TEXT NOT NULL,
  actualizadoEn          TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_productos_local ON productos(localId);
CREATE INDEX IF NOT EXISTS idx_productos_catalogo ON productos(activo, stock, categoria, dieta);

CREATE TABLE IF NOT EXISTS pedidos (
  id                     INTEGER PRIMARY KEY AUTOINCREMENT,
  usuarioId              TEXT NOT NULL,
  productoId             INTEGER NOT NULL REFERENCES productos(id),
  cantidad               INTEGER NOT NULL CHECK (cantidad > 0),
  precioUnitarioCentimos INTEGER NOT NULL,
  subtotalCentimos INTEGER NOT NULL,
  comisionCentimos INTEGER NOT NULL,
  montoComercioCentimos INTEGER NOT NULL,
  tipoEntrega            TEXT NOT NULL CHECK (tipoEntrega IN ('RECOJO','DELIVERY')),
  direccionEntrega       TEXT,
  comentario             TEXT NOT NULL DEFAULT '',
  estado                 TEXT NOT NULL CHECK (estado IN ('RESERVADO','COMPLETADO','CANCELADO')),
  creadoEn               TEXT NOT NULL,
  actualizadoEn          TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pedidos_usuario ON pedidos(usuarioId, estado);

CREATE TABLE IF NOT EXISTS favoritos (
  usuarioId TEXT NOT NULL,
  localId   INTEGER NOT NULL REFERENCES locales(id),
  creadoEn  TEXT NOT NULL,
  PRIMARY KEY (usuarioId, localId)
);
`;

const LOCALES = [
  [1, 'Panadería El Trigal', 'Av. España 850, Trujillo', '11:00 a. m. a 9:00 p. m.', 'Panadería', -8.1116, -79.0288],
  [2, 'Verde Cocina', 'Av. Larco 410, Trujillo', '12:00 p. m. a 8:00 p. m.', 'Restaurante', -8.1189, -79.0365],
  [3, 'Dulce Día', 'Jr. Pizarro 635, Trujillo', '11:00 a. m. a 7:00 p. m.', 'Pastelería', -8.1102, -79.0270],
];

// Precios en céntimos de sol. Todos cumplen el descuento mínimo de 40 %.
const PRODUCTOS = [
  [1, 'Pack de panes integrales', 'Seis panes integrales horneados hoy.', 'Panadería', 'Vegetariano', 2000, 1100, 5, 500],
  [1, 'Sándwich del día', 'Pan baguette con pollo deshilachado y verduras.', 'Comida preparada', 'Omnívoro', 1800, 900, 3, 280],
  [2, 'Ensalada de temporada', 'Mix de hojas, quinua y vinagreta de maracuyá.', 'Comida preparada', 'Vegetariano', 2500, 1500, 4, 350],
  [2, 'Bowl vegetal', 'Arroz integral, garbanzos y vegetales salteados.', 'Comida preparada', 'Vegano', 2800, 1500, 2, 420],
  [3, 'Porción de torta', 'Torta de chocolate de la vitrina del día.', 'Postres', 'Vegetariano', 1600, 900, 6, 180],
  [1, 'Empanadas de queso', 'Tres empanadas horneadas por la mañana.', 'Panadería', 'Vegetariano', 1500, 800, 4, 300],
  [3, 'Alfajores artesanales', 'Caja de cuatro alfajores de manjar blanco.', 'Postres', 'Vegetariano', 1200, 700, 5, 200],
];

function ahora() { return new Date().toISOString(); }

/** Abre la base (archivo o memoria), crea el esquema y carga datos iniciales si está vacía. */
function abrir(ruta = ':memory:') {
  const db = new DatabaseSync(ruta);
  db.exec(ESQUEMA);
  const { n } = db.prepare('SELECT COUNT(*) AS n FROM locales').get();
  if (n === 0) {
    const t = ahora();
    transaccion(db, () => {
      const insLocal = db.prepare('INSERT INTO locales VALUES (?,?,?,?,?,?,?)');
      LOCALES.forEach((l) => insLocal.run(...l));
      const insProd = db.prepare(`INSERT INTO productos
        (localId,nombre,descripcion,categoria,dieta,precioOriginalCentimos,precioFinalCentimos,stock,pesoGramos,activo,creadoEn,actualizadoEn)
        VALUES (?,?,?,?,?,?,?,?,?,1,?,?)`);
      PRODUCTOS.forEach((p) => insProd.run(...p, t, t));
    });
  }
  return db;
}

/** Ejecuta `fn` en una transacción; revierte si lanza un error. */
function transaccion(db, fn) {
  db.exec('BEGIN IMMEDIATE');
  try {
    const r = fn();
    db.exec('COMMIT');
    return r;
  } catch (e) {
    db.exec('ROLLBACK');
    throw e;
  }
}

module.exports = { abrir, transaccion, ahora };
