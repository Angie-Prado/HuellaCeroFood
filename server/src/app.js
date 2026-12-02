'use strict';

const express = require('express');
const { ApiError, errores, cuerpoError } = require('./errores');
const { transaccion, ahora } = require('./db');
const { validarProducto, validarPedido, paginacion, porcentajeDescuento,
  CATEGORIAS, DIETAS, DESCUENTO_MINIMO, calcularComisionYMontos } = require('./reglas');
const VERSION = '1.0.0';

/** Convierte una fila de producto a su representación JSON pública. */
function productoJson(f) {
  return {
    id: f.id,
    localId: f.localId,
    localNombre: f.localNombre,
    nombre: f.nombre,
    descripcion: f.descripcion,
    categoria: f.categoria,
    dieta: f.dieta,
    precioOriginalCentimos: f.precioOriginalCentimos,
    precioFinalCentimos: f.precioFinalCentimos,
    descuentoPorcentaje: porcentajeDescuento(f.precioOriginalCentimos, f.precioFinalCentimos),
    stock: f.stock,
    pesoGramos: f.pesoGramos,
    creadoEn: f.creadoEn,
    actualizadoEn: f.actualizadoEn,
  };
}

function pedidoJson(f) {
  return {
    id: f.id,
    productoId: f.productoId,
    productoNombre: f.productoNombre,
    localId: f.localId,
    localNombre: f.localNombre,
    cantidad: f.cantidad,
    precioUnitarioCentimos: f.precioUnitarioCentimos,
    totalCentimos: f.cantidad * f.precioUnitarioCentimos,
    tipoEntrega: f.tipoEntrega,
    direccionEntrega: f.direccionEntrega,
    comentario: f.comentario,
    estado: f.estado,
    creadoEn: f.creadoEn,
    actualizadoEn: f.actualizadoEn,
  };
}

const SQL_PRODUCTO = `SELECT p.*, l.nombre AS localNombre FROM productos p JOIN locales l ON l.id = p.localId`;
const SQL_PEDIDO = `SELECT pe.*, p.nombre AS productoNombre, p.localId, l.nombre AS localNombre
  FROM pedidos pe JOIN productos p ON p.id = pe.productoId JOIN locales l ON l.id = p.localId`;

function idParam(valor, recurso) {
  const id = Number(valor);
  if (!Number.isInteger(id) || id < 1) throw errores.noEncontrado(recurso);
  return id;
}

/** Identificación simulada. En el MVP se reemplaza por un token de autenticación. */
function usuarioId(req) {
  if (!req.usuario || !req.usuario.uid) {
    throw errores.noAutenticado('Authorization');
  }
  return req.usuario.uid;
}

function comercioId(req, db) {
  const valor = (req.get('X-Local-Id') || '').trim();
  if (!valor) throw errores.noAutenticado('X-Local-Id');
  const id = Number(valor);
  if (!Number.isInteger(id) || !db.prepare('SELECT 1 FROM locales WHERE id = ?').get(id)) {
    throw errores.prohibido('El comercio indicado no está registrado.');
  }
  return id;
}

function crearApp(db, opciones = {}) {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '32kb' }));

  if (opciones.latenciaMs > 0) {
    app.use((req, res, next) => setTimeout(next, opciones.latenciaMs));
  }

  const api = express.Router();

  function autenticar(req, res, next) {
    const cabecera = req.get('Authorization') || '';
    const coincidencia = cabecera.match(/^Bearer\s+(.+)$/i);

    if (!coincidencia) {
      return res.status(401).json({
        error: {
          codigo: 'NO_AUTENTICADO',
          mensaje: 'Se requiere un token de Firebase.',
        },
      });
    }

    const token = coincidencia[1];
    const verificar = opciones.verificarToken || ((t) => Promise.resolve({ uid: t }));

    verificar(token)
      .then((usuario) => {
        req.usuario = { uid: usuario.uid };
        next();
      })
      .catch(() => {
        res.status(401).json({
          error: {
            codigo: 'TOKEN_INVALIDO',
            mensaje: 'El token es inválido o ha expirado.',
          },
        });
      });
  }

  api.use('/pedidos', autenticar);
  api.use('/favoritos', autenticar);

  // ---------- Salud y catálogos de referencia
  api.get('/salud', (req, res) => res.json({ estado: 'ok', version: VERSION, hora: ahora() }));

  api.get('/catalogos', (req, res) =>
    res.json({ categorias: CATEGORIAS, dietas: DIETAS, descuentoMinimoPorcentaje: DESCUENTO_MINIMO }));

  // ---------- Locales
  const SQL_LOCAL = `SELECT l.*, (SELECT COUNT(*) FROM productos p
      WHERE p.localId = l.id AND p.activo = 1 AND p.stock > 0) AS productosActivos FROM locales l`;

  api.get('/locales', (req, res) => {
    res.json(db.prepare(`${SQL_LOCAL} ORDER BY l.nombre`).all());
  });

  api.get('/locales/:id', (req, res) => {
    const local = db.prepare(`${SQL_LOCAL} WHERE l.id = ?`).get(idParam(req.params.id, 'El local'));
    if (!local) throw errores.noEncontrado('El local');
    res.json(local);
  });

  api.get('/locales/:id/productos', (req, res) => {
    const id = idParam(req.params.id, 'El local');
    if (!db.prepare('SELECT 1 FROM locales WHERE id = ?').get(id)) throw errores.noEncontrado('El local');
    const filas = db.prepare(`${SQL_PRODUCTO} WHERE p.localId = ? AND p.activo = 1 ORDER BY p.actualizadoEn DESC, p.id DESC`).all(id);
    res.json(filas.map(productoJson));
  });

  // ---------- Productos (catálogo público + CRUD del comercio)
  api.get('/productos', (req, res) => {
    const { pagina, tamano } = paginacion(req.query);
    const filtros = ['p.activo = 1', 'p.stock > 0'];
    const args = [];
    if (req.query.categoria) { filtros.push('p.categoria = ?'); args.push(String(req.query.categoria)); }
    if (req.query.dieta) { filtros.push('p.dieta = ?'); args.push(String(req.query.dieta)); }
    if (req.query.localId) { filtros.push('p.localId = ?'); args.push(Number(req.query.localId)); }
    if (req.query.q) { filtros.push('p.nombre LIKE ?'); args.push(`%${String(req.query.q).slice(0, 40)}%`); }
    const where = `WHERE ${filtros.join(' AND ')}`;
    const { total } = db.prepare(`SELECT COUNT(*) AS total FROM productos p ${where}`).get(...args);
    const filas = db.prepare(`${SQL_PRODUCTO} ${where} ORDER BY p.actualizadoEn DESC, p.id DESC LIMIT ? OFFSET ?`)
      .all(...args, tamano, (pagina - 1) * tamano);
    res.json({ items: filas.map(productoJson), pagina, tamano, total, totalPaginas: Math.ceil(total / tamano) });
  });

  function productoActivo(id) {
    const f = db.prepare(`${SQL_PRODUCTO} WHERE p.id = ? AND p.activo = 1`).get(id);
    if (!f) throw errores.noEncontrado('El producto');
    return f;
  }

  api.get('/productos/:id', (req, res) => {
    res.json(productoJson(productoActivo(idParam(req.params.id, 'El producto'))));
  });

  api.post('/productos', autenticar, (req, res) => {
    const localId = comercioId(req, db);
    const p = validarProducto(req.body, { esCreacion: true });
    const t = ahora();
    const { lastInsertRowid } = db.prepare(`INSERT INTO productos
      (localId,nombre,descripcion,categoria,dieta,precioOriginalCentimos,precioFinalCentimos,stock,pesoGramos,activo,creadoEn,actualizadoEn)
      VALUES (?,?,?,?,?,?,?,?,?,1,?,?)`).run(localId, p.nombre, p.descripcion, p.categoria, p.dieta,
      p.precioOriginalCentimos, p.precioFinalCentimos, p.stock, p.pesoGramos, t, t);
    const creado = productoJson(productoActivo(Number(lastInsertRowid)));
    res.status(201).location(`/api/v1/productos/${creado.id}`).json(creado);
  });

  api.put('/productos/:id', autenticar, (req, res) => {
    const localId = comercioId(req, db);
    const id = idParam(req.params.id, 'El producto');
    const actual = productoActivo(id);
    if (actual.localId !== localId) throw errores.prohibido('Solo puedes editar productos de tu comercio.');
    const p = validarProducto(req.body, { esCreacion: false });
    db.prepare(`UPDATE productos SET nombre=?, descripcion=?, categoria=?, dieta=?, precioOriginalCentimos=?,
      precioFinalCentimos=?, stock=?, pesoGramos=?, actualizadoEn=? WHERE id=?`)
      .run(p.nombre, p.descripcion, p.categoria, p.dieta, p.precioOriginalCentimos, p.precioFinalCentimos,
        p.stock, p.pesoGramos, ahora(), id);
    res.json(productoJson(productoActivo(id)));
  });

  api.delete('/productos/:id', autenticar, (req, res) => {
    const localId = comercioId(req, db);
    const id = idParam(req.params.id, 'El producto');
    const actual = productoActivo(id);
    if (actual.localId !== localId) throw errores.prohibido('Solo puedes eliminar productos de tu comercio.');
    const { n } = db.prepare(`SELECT COUNT(*) AS n FROM pedidos WHERE productoId = ? AND estado = 'RESERVADO'`).get(id);
    if (n > 0) {
      throw errores.conflicto('PRODUCTO_CON_RESERVAS',
        `El producto tiene ${n} pedido(s) reservado(s). Espera a que se completen o cancelen.`);
    }
    db.prepare('UPDATE productos SET activo = 0, actualizadoEn = ? WHERE id = ?').run(ahora(), id);
    res.status(204).end();
  });

  // ---------- Pedidos del usuario
  function pedidoDelUsuario(id, usuario) {
    const f = db.prepare(`${SQL_PEDIDO} WHERE pe.id = ? AND pe.usuarioId = ?`).get(id, usuario);
    if (!f) throw errores.noEncontrado('El pedido');
    return f;
  }

  api.get('/pedidos', (req, res) => {
    const usuario = usuarioId(req);
    const filas = db.prepare(`${SQL_PEDIDO} WHERE pe.usuarioId = ? ORDER BY pe.creadoEn DESC, pe.id DESC`).all(usuario);
    res.json(filas.map(pedidoJson));
  });

  api.get('/pedidos/:id', (req, res) => {
    const usuario = usuarioId(req);
    res.json(pedidoJson(pedidoDelUsuario(idParam(req.params.id, 'El pedido'), usuario)));
  });

  api.post('/pedidos', (req, res) => {
    const usuario = usuarioId(req);
    const p = validarPedido(req.body, { esCreacion: true });

    const id = transaccion(db, () => {
      const prod = db.prepare('SELECT * FROM productos WHERE id = ? AND activo = 1').get(p.productoId);
      if (!prod) throw errores.noEncontrado('El producto');
      if (prod.stock < p.cantidad) {
        throw errores.conflicto('STOCK_INSUFICIENTE',
          prod.stock === 0 ? 'El producto ya no tiene unidades disponibles.'
            : `Solo quedan ${prod.stock} unidad(es) disponibles.`);
      }

      // Cálculo interno de la comisión según regla de negocio
      const calculo = calcularComisionYMontos(prod.precioFinalCentimos, p.cantidad);

      const t = ahora();
      db.prepare('UPDATE productos SET stock = stock - ?, actualizadoEn = ? WHERE id = ?').run(p.cantidad, t, prod.id);

      const r = db.prepare(`INSERT INTO pedidos (usuarioId, productoId, cantidad, precioUnitarioCentimos,
        subtotalCentimos, comisionCentimos, montoComercioCentimos,
        tipoEntrega, direccionEntrega, comentario, estado, creadoEn, actualizadoEn)
        VALUES (?,?,?,?,?,?,?,?,?,?,'RESERVADO',?,?)`)
        .run(
          usuario,
          prod.id,
          p.cantidad,
          prod.precioFinalCentimos,
          calculo.subtotal,
          calculo.comisionPlataforma,
          calculo.montoComercio,
          p.tipoEntrega,
          p.direccionEntrega,
          p.comentario,
          t,
          t
        );

      return Number(r.lastInsertRowid);
    });

    res.status(201).location(`/api/v1/pedidos/${id}`).json(pedidoJson(pedidoDelUsuario(id, usuario)));
  });

  api.put('/pedidos/:id', (req, res) => {
    const usuario = usuarioId(req);
    const id = idParam(req.params.id, 'El pedido');
    const p = validarPedido(req.body, { esCreacion: false });
    transaccion(db, () => {
      const actual = pedidoDelUsuario(id, usuario);
      if (actual.estado !== 'RESERVADO') {
        throw errores.conflicto('PEDIDO_NO_EDITABLE', 'Solo se puede modificar un pedido reservado.');
      }
      const diferencia = p.cantidad - actual.cantidad;
      const t = ahora();
      if (diferencia !== 0) {
        const prod = db.prepare('SELECT stock FROM productos WHERE id = ?').get(actual.productoId);
        if (diferencia > prod.stock) {
          throw errores.conflicto('STOCK_INSUFICIENTE',
            `Solo puedes agregar ${prod.stock} unidad(es) más a este pedido.`);
        }
        db.prepare('UPDATE productos SET stock = stock - ?, actualizadoEn = ? WHERE id = ?').run(diferencia, t, actual.productoId);
      }
      db.prepare(`UPDATE pedidos SET cantidad=?, tipoEntrega=?, direccionEntrega=?, comentario=?, actualizadoEn=? WHERE id=?`)
        .run(p.cantidad, p.tipoEntrega, p.direccionEntrega, p.comentario, t, id);
    });
    res.json(pedidoJson(pedidoDelUsuario(id, usuario)));
  });

  api.delete('/pedidos/:id', (req, res) => {
    const usuario = usuarioId(req);
    const id = idParam(req.params.id, 'El pedido');
    transaccion(db, () => {
      const actual = pedidoDelUsuario(id, usuario);
      if (actual.estado !== 'RESERVADO') {
        throw errores.conflicto('PEDIDO_NO_CANCELABLE', 'Este pedido ya fue cancelado o completado.');
      }
      const t = ahora();
      db.prepare('UPDATE productos SET stock = stock + ?, actualizadoEn = ? WHERE id = ?').run(actual.cantidad, t, actual.productoId);
      db.prepare(`UPDATE pedidos SET estado = 'CANCELADO', actualizadoEn = ? WHERE id = ?`).run(t, id);
    });
    res.status(204).end();
  });

  // ---------- Favoritos del usuario
  api.get('/favoritos', (req, res) => {
    const usuario = usuarioId(req);
    const filas = db.prepare(`SELECT l.* FROM favoritos f JOIN locales l ON l.id = f.localId
      WHERE f.usuarioId = ? ORDER BY f.creadoEn DESC`).all(usuario);
    res.json(filas);
  });

  api.put('/favoritos/:localId', (req, res) => {
    const usuario = usuarioId(req);
    const localId = idParam(req.params.localId, 'El local');
    if (!db.prepare('SELECT 1 FROM locales WHERE id = ?').get(localId)) throw errores.noEncontrado('El local');
    db.prepare('INSERT OR IGNORE INTO favoritos (usuarioId, localId, creadoEn) VALUES (?,?,?)').run(usuario, localId, ahora());
    res.status(204).end();
  });

  api.delete('/favoritos/:localId', (req, res) => {
    const usuario = usuarioId(req);
    const localId = idParam(req.params.localId, 'El local');
    db.prepare('DELETE FROM favoritos WHERE usuarioId = ? AND localId = ?').run(usuario, localId);
    res.status(204).end();
  });

  app.use('/api/v1', api);

  app.use((req, res) => res.status(404).json(cuerpoError(errores.noEncontrado('La ruta'))));

  app.use((err, req, res, next) => {
    if (err instanceof ApiError) return res.status(err.status).json(cuerpoError(err));
    if (err.type === 'entity.parse.failed') {
      return res.status(400).json(cuerpoError(errores.validacion({ cuerpo: 'El JSON enviado no es válido.' })));
    }
    if (err.type === 'entity.too.large') {
      return res.status(413).json({ error: { codigo: 'CUERPO_DEMASIADO_GRANDE', mensaje: 'La solicitud es demasiado grande.' } });
    }
    if (!opciones.silencioso) console.error(err);
    return res.status(500).json({ error: { codigo: 'ERROR_INTERNO', mensaje: 'Ocurrió un error inesperado en el servidor.' } });
  });

  return app;
}

module.exports = { crearApp, VERSION };
