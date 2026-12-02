'use strict';

const { test, describe, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const request = require('supertest');
const { abrir } = require('../src/db');
const { crearApp } = require('../src/app');

const USR = { Authorization: 'Bearer usr-prueba' };
const OTRO = { Authorization: 'Bearer usr-otro' };
const COMERCIO_1 = { Authorization: 'Bearer comercio-1', 'X-Local-Id': '1' };
const COMERCIO_2 = { Authorization: 'Bearer comercio-2', 'X-Local-Id': '2' };

const productoValido = () => ({
  nombre: 'Pan de yema',
  descripcion: 'Bolsa de seis unidades.',
  categoria: 'Panadería',
  dieta: 'Vegetariano',
  precioOriginalCentimos: 2000,
  precioFinalCentimos: 1100,
  stock: 3,
  pesoGramos: 400,
});

let app;
let db;
beforeEach(() => {
  db = abrir(':memory:');
  app = crearApp(db, { silencioso: true });
});

const stockDe = (id) => db.prepare('SELECT stock FROM productos WHERE id = ?').get(id).stock;

describe('Salud y referencias', () => {
  test('GET /salud responde ok', async () => {
    const r = await request(app).get('/api/v1/salud').expect(200);
    assert.equal(r.body.estado, 'ok');
    assert.match(r.headers['content-type'], /json/);
  });

  test('GET /catalogos expone categorías, dietas y descuento mínimo', async () => {
    const r = await request(app).get('/api/v1/catalogos').expect(200);
    assert.ok(r.body.categorias.includes('Panadería'));
    assert.deepEqual(r.body.dietas, ['Vegano', 'Vegetariano', 'Omnívoro']);
    assert.equal(r.body.descuentoMinimoPorcentaje, 40);
  });

  test('ruta inexistente devuelve 404 con formato de error', async () => {
    const r = await request(app).get('/api/v1/no-existe').expect(404);
    assert.equal(r.body.error.codigo, 'NO_ENCONTRADO');
  });

  test('JSON mal formado devuelve 400', async () => {
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .set('Content-Type', 'application/json').send('{"cantidad":').expect(400);
    assert.equal(r.body.error.codigo, 'VALIDACION');
  });
});

describe('Locales', () => {
  test('lista los locales con su número de productos activos', async () => {
    const r = await request(app).get('/api/v1/locales').expect(200);
    assert.equal(r.body.length, 3);
    const trigal = r.body.find((l) => l.id === 1);
    assert.equal(trigal.productosActivos, 3);
    assert.equal(typeof trigal.latitud, 'number');
  });

  test('detalle de local inexistente devuelve 404', async () => {
    await request(app).get('/api/v1/locales/99').expect(404);
    await request(app).get('/api/v1/locales/abc').expect(404);
  });

  test('panel del comercio incluye productos agotados', async () => {
    db.prepare('UPDATE productos SET stock = 0 WHERE id = 1').run();
    const r = await request(app).get('/api/v1/locales/1/productos').expect(200);
    assert.ok(r.body.some((p) => p.id === 1 && p.stock === 0));
    const cat = await request(app).get('/api/v1/productos?localId=1').expect(200);
    assert.ok(!cat.body.items.some((p) => p.id === 1));
  });
});

describe('Productos: lectura (R)', () => {
  test('catálogo paginado con metadatos', async () => {
    const r = await request(app).get('/api/v1/productos?pagina=1&tamano=3').expect(200);
    assert.equal(r.body.items.length, 3);
    assert.equal(r.body.total, 7);
    assert.equal(r.body.totalPaginas, 3);
    const ultima = await request(app).get('/api/v1/productos?pagina=3&tamano=3').expect(200);
    assert.equal(ultima.body.items.length, 1);
  });

  test('filtra por categoría y dieta', async () => {
    const r = await request(app).get('/api/v1/productos')
      .query({ categoria: 'Comida preparada', dieta: 'Vegano' }).expect(200);
    assert.equal(r.body.total, 1);
    assert.equal(r.body.items[0].nombre, 'Bowl vegetal');
  });

  test('calcula el descuento real y no muestra productos sin stock', async () => {
    db.prepare('UPDATE productos SET stock = 0 WHERE id = 2').run();
    const r = await request(app).get('/api/v1/productos').expect(200);
    assert.ok(!r.body.items.some((p) => p.id === 2));
    const pan = r.body.items.find((p) => p.id === 1);
    assert.equal(pan.descuentoPorcentaje, 45);
    assert.equal(pan.localNombre, 'Panadería El Trigal');
  });

  test('paginación inválida devuelve 400', async () => {
    const r = await request(app).get('/api/v1/productos?tamano=500').expect(400);
    assert.ok(r.body.error.campos.tamano);
  });

  test('detalle de producto y 404', async () => {
    const r = await request(app).get('/api/v1/productos/3').expect(200);
    assert.equal(r.body.nombre, 'Ensalada de temporada');
    await request(app).get('/api/v1/productos/999').expect(404);
  });
});

describe('Productos: crear, actualizar y eliminar (C, U, D)', () => {
  test('crea un producto con 201, Location y datos del comercio', async () => {
    const r = await request(app).post('/api/v1/productos').set(COMERCIO_1).send(productoValido()).expect(201);
    assert.equal(r.headers.location, `/api/v1/productos/${r.body.id}`);
    assert.equal(r.body.localId, 1);
    assert.equal(r.body.descuentoPorcentaje, 45);
    const cat = await request(app).get('/api/v1/productos?q=yema').expect(200);
    assert.equal(cat.body.total, 1);
  });

  test('ignora un localId enviado en el cuerpo: usa el del comercio autenticado', async () => {
    const r = await request(app).post('/api/v1/productos').set(COMERCIO_2)
      .send({ ...productoValido(), localId: 1 }).expect(201);
    assert.equal(r.body.localId, 2);
  });

  test('sin cabecera de comercio devuelve 401', async () => {
    const r = await request(app).post('/api/v1/productos').send(productoValido()).expect(401);
    assert.equal(r.body.error.codigo, 'NO_AUTENTICADO');
  });

  test('comercio inexistente devuelve 403', async () => {
    await request(app).post('/api/v1/productos').set({ Authorization: 'Bearer comercio-77', 'X-Local-Id': '77' }).send(productoValido()).expect(403);
  });

  test('rechaza descuento menor a 40 % con 422 (S/ 20 a S/ 15)', async () => {
    const r = await request(app).post('/api/v1/productos').set(COMERCIO_1)
      .send({ ...productoValido(), precioFinalCentimos: 1500 }).expect(422);
    assert.equal(r.body.error.codigo, 'DESCUENTO_INSUFICIENTE');
    assert.ok(r.body.error.campos.precioFinalCentimos);
  });

  test('acepta exactamente 40 % (S/ 20 a S/ 12)', async () => {
    await request(app).post('/api/v1/productos').set(COMERCIO_1)
      .send({ ...productoValido(), precioFinalCentimos: 1200 }).expect(201);
  });

  test('rechaza precio final mayor o igual al original con 422', async () => {
    const r = await request(app).post('/api/v1/productos').set(COMERCIO_1)
      .send({ ...productoValido(), precioFinalCentimos: 2000 }).expect(422);
    assert.equal(r.body.error.codigo, 'PRECIO_INVALIDO');
  });

  test('valida campos obligatorios, tipos y opciones con 400', async () => {
    const r = await request(app).post('/api/v1/productos').set(COMERCIO_1)
      .send({ nombre: 'P', categoria: 'Mariscos', dieta: 'Vegetariano', precioOriginalCentimos: '20',
        precioFinalCentimos: 1100, stock: 0, pesoGramos: 400 }).expect(400);
    const c = r.body.error.campos;
    assert.ok(c.nombre && c.categoria && c.precioOriginalCentimos && c.stock);
    assert.equal(c.dieta, undefined);
  });

  test('actualiza su propio producto (PUT) y permite stock 0', async () => {
    const r = await request(app).put('/api/v1/productos/1').set(COMERCIO_1)
      .send({ ...productoValido(), nombre: 'Pack de panes integrales x8', stock: 0 }).expect(200);
    assert.equal(r.body.nombre, 'Pack de panes integrales x8');
    assert.equal(r.body.stock, 0);
  });

  test('no permite editar ni eliminar productos de otro comercio (403)', async () => {
    await request(app).put('/api/v1/productos/1').set(COMERCIO_2).send(productoValido()).expect(403);
    await request(app).delete('/api/v1/productos/1').set(COMERCIO_2).expect(403);
  });

  test('elimina (baja lógica) con 204 y luego responde 404', async () => {
    await request(app).delete('/api/v1/productos/6').set(COMERCIO_1).expect(204);
    await request(app).get('/api/v1/productos/6').expect(404);
    await request(app).delete('/api/v1/productos/6').set(COMERCIO_1).expect(404);
  });

  test('no elimina un producto con pedidos reservados (409)', async () => {
    await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 1, cantidad: 1, tipoEntrega: 'RECOJO' }).expect(201);
    const r = await request(app).delete('/api/v1/productos/1').set(COMERCIO_1).expect(409);
    assert.equal(r.body.error.codigo, 'PRODUCTO_CON_RESERVAS');
  });
});

describe('Pedidos: CRUD con stock real', () => {
  test('requiere identificación del usuario (401)', async () => {
    await request(app).get('/api/v1/pedidos').expect(401);
  });

  test('crear reserva descuenta stock y fija el precio del momento', async () => {
    const antes = stockDe(1);
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 1, cantidad: 2, tipoEntrega: 'RECOJO', comentario: 'Paso a las 6 p. m.' }).expect(201);
    assert.equal(r.body.estado, 'RESERVADO');
    assert.equal(r.body.totalCentimos, 2200);
    assert.equal(r.body.direccionEntrega, null);
    assert.equal(stockDe(1), antes - 2);
  });

  test('delivery exige dirección (400)', async () => {
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 1, cantidad: 1, tipoEntrega: 'DELIVERY' }).expect(400);
    assert.ok(r.body.error.campos.direccionEntrega);
  });

  test('stock insuficiente devuelve 409 y no modifica el stock', async () => {
    const antes = stockDe(4);
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 4, cantidad: antes + 1, tipoEntrega: 'RECOJO' }).expect(409);
    assert.equal(r.body.error.codigo, 'STOCK_INSUFICIENTE');
    assert.equal(stockDe(4), antes);
  });

  test('producto inexistente devuelve 404', async () => {
    await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 999, cantidad: 1, tipoEntrega: 'RECOJO' }).expect(404);
  });

  test('cada usuario ve solo sus pedidos', async () => {
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 3, cantidad: 1, tipoEntrega: 'RECOJO' }).expect(201);
    const mios = await request(app).get('/api/v1/pedidos').set(USR).expect(200);
    assert.equal(mios.body.length, 1);
    const ajenos = await request(app).get('/api/v1/pedidos').set(OTRO).expect(200);
    assert.equal(ajenos.body.length, 0);
    await request(app).get(`/api/v1/pedidos/${r.body.id}`).set(OTRO).expect(404);
  });

  test('actualizar (PUT) ajusta el stock según la diferencia de cantidad', async () => {
    const inicial = stockDe(5);
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 5, cantidad: 1, tipoEntrega: 'RECOJO' }).expect(201);
    const u = await request(app).put(`/api/v1/pedidos/${r.body.id}`).set(USR)
      .send({ cantidad: 3, tipoEntrega: 'DELIVERY', direccionEntrega: 'Av. América Sur 1200, Trujillo' }).expect(200);
    assert.equal(u.body.cantidad, 3);
    assert.equal(u.body.tipoEntrega, 'DELIVERY');
    assert.equal(stockDe(5), inicial - 3);
    await request(app).put(`/api/v1/pedidos/${r.body.id}`).set(USR)
      .send({ cantidad: 1, tipoEntrega: 'RECOJO' }).expect(200);
    assert.equal(stockDe(5), inicial - 1);
  });

  test('actualizar por encima del stock disponible devuelve 409', async () => {
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 4, cantidad: 1, tipoEntrega: 'RECOJO' }).expect(201);
    await request(app).put(`/api/v1/pedidos/${r.body.id}`).set(USR)
      .send({ cantidad: 10, tipoEntrega: 'RECOJO' }).expect(409);
  });

  test('cancelar (DELETE) devuelve el stock y no se puede repetir', async () => {
    const inicial = stockDe(3);
    const r = await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 3, cantidad: 2, tipoEntrega: 'RECOJO' }).expect(201);
    assert.equal(stockDe(3), inicial - 2);
    await request(app).delete(`/api/v1/pedidos/${r.body.id}`).set(USR).expect(204);
    assert.equal(stockDe(3), inicial);
    const d = await request(app).get(`/api/v1/pedidos/${r.body.id}`).set(USR).expect(200);
    assert.equal(d.body.estado, 'CANCELADO');
    const again = await request(app).delete(`/api/v1/pedidos/${r.body.id}`).set(USR).expect(409);
    assert.equal(again.body.error.codigo, 'PEDIDO_NO_CANCELABLE');
    await request(app).put(`/api/v1/pedidos/${r.body.id}`).set(USR)
      .send({ cantidad: 1, tipoEntrega: 'RECOJO' }).expect(409);
  });

  test('cantidad fuera de rango devuelve 400', async () => {
    await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 1, cantidad: 0, tipoEntrega: 'RECOJO' }).expect(400);
    await request(app).post('/api/v1/pedidos').set(USR)
      .send({ productoId: 1, cantidad: 11, tipoEntrega: 'RECOJO' }).expect(400);
  });
});

describe('Favoritos', () => {
  test('agregar es idempotente y listar devuelve los locales', async () => {
    await request(app).put('/api/v1/favoritos/2').set(USR).expect(204);
    await request(app).put('/api/v1/favoritos/2').set(USR).expect(204);
    const r = await request(app).get('/api/v1/favoritos').set(USR).expect(200);
    assert.equal(r.body.length, 1);
    assert.equal(r.body[0].nombre, 'Verde Cocina');
  });

  test('quitar es idempotente', async () => {
    await request(app).put('/api/v1/favoritos/1').set(USR).expect(204);
    await request(app).delete('/api/v1/favoritos/1').set(USR).expect(204);
    await request(app).delete('/api/v1/favoritos/1').set(USR).expect(204);
    const r = await request(app).get('/api/v1/favoritos').set(USR).expect(200);
    assert.equal(r.body.length, 0);
  });

  test('local inexistente devuelve 404', async () => {
    await request(app).put('/api/v1/favoritos/50').set(USR).expect(404);
  });
});
