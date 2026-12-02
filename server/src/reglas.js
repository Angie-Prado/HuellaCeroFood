'use strict';

const { errores } = require('./errores');

const CATEGORIAS = ['Panadería', 'Comida preparada', 'Postres', 'Bebidas', 'Frutas y verduras'];
const DIETAS = ['Vegano', 'Vegetariano', 'Omnívoro'];
const TIPOS_ENTREGA = ['RECOJO', 'DELIVERY'];
const DESCUENTO_MINIMO = 40; // Regla de negocio 1 de la propuesta.

const esEntero = (v) => Number.isInteger(v);

/** Porcentaje de descuento redondeado hacia abajo, igual que en la app. */
function porcentajeDescuento(original, final) {
  if (!original || original <= 0) return 0;
  return Math.floor(((original - final) * 100) / original);
}

const TasaComision = 0.12; // 12% de comisión para la plataforma

function calcularComisionYMontos(precioFinal, cantidad) {
    const subtotal = precioFinal * cantidad;
    const comisionPlataforma = Number((subtotal * TasaComision).toFixed(2));
    const montoComercio = Number((subtotal - comisionPlataforma).toFixed(2));

    return {
        subtotal,
        comisionPlataforma, // Lo que gana HuellaCero Food
        montoComercio       // Lo que se le paga al restaurante/tienda
    };
}

function texto(campos, cuerpo, nombre, { min = 1, max, requerido = true }) {
  const v = cuerpo[nombre];
  if (v === undefined || v === null || v === '') {
    if (requerido) campos[nombre] = 'Es obligatorio.';
    return undefined;
  }
  if (typeof v !== 'string') { campos[nombre] = 'Debe ser texto.'; return undefined; }
  const limpio = v.trim();
  if (limpio.length < min) campos[nombre] = `Debe tener al menos ${min} caracteres.`;
  else if (max && limpio.length > max) campos[nombre] = `Debe tener como máximo ${max} caracteres.`;
  return limpio;
}

function entero(campos, cuerpo, nombre, { min, max }) {
  const v = cuerpo[nombre];
  if (v === undefined || v === null) { campos[nombre] = 'Es obligatorio.'; return undefined; }
  if (!esEntero(v)) { campos[nombre] = 'Debe ser un número entero.'; return undefined; }
  if (v < min || v > max) campos[nombre] = `Debe estar entre ${min} y ${max}.`;
  return v;
}

function opcion(campos, cuerpo, nombre, opciones) {
  const v = cuerpo[nombre];
  if (v === undefined || v === null || v === '') { campos[nombre] = 'Es obligatorio.'; return undefined; }
  if (!opciones.includes(v)) campos[nombre] = `Valor no permitido. Opciones: ${opciones.join(', ')}.`;
  return v;
}

function exigirObjeto(cuerpo) {
  if (!cuerpo || typeof cuerpo !== 'object' || Array.isArray(cuerpo)) {
    throw errores.validacion({ cuerpo: 'Se esperaba un objeto JSON.' });
  }
}

/** Valida un producto publicado por un comercio (crear o actualizar). */
function validarProducto(cuerpo, { esCreacion }) {
  exigirObjeto(cuerpo);
  const campos = {};
  const p = {
    nombre: texto(campos, cuerpo, 'nombre', { min: 3, max: 80 }),
    descripcion: texto(campos, cuerpo, 'descripcion', { min: 0, max: 280, requerido: false }) ?? '',
    categoria: opcion(campos, cuerpo, 'categoria', CATEGORIAS),
    dieta: opcion(campos, cuerpo, 'dieta', DIETAS),
    precioOriginalCentimos: entero(campos, cuerpo, 'precioOriginalCentimos', { min: 100, max: 100000 }),
    precioFinalCentimos: entero(campos, cuerpo, 'precioFinalCentimos', { min: 50, max: 100000 }),
    stock: entero(campos, cuerpo, 'stock', { min: esCreacion ? 1 : 0, max: 999 }),
    pesoGramos: entero(campos, cuerpo, 'pesoGramos', { min: 1, max: 20000 }),
  };
  if (Object.keys(campos).length) throw errores.validacion(campos);

  if (p.precioFinalCentimos >= p.precioOriginalCentimos) {
    throw errores.reglaNegocio('PRECIO_INVALIDO',
      'El precio final debe ser menor que el precio original.',
      { precioFinalCentimos: 'Debe ser menor que el precio original.' });
  }
  const descuento = porcentajeDescuento(p.precioOriginalCentimos, p.precioFinalCentimos);
  if (descuento < DESCUENTO_MINIMO) {
    throw errores.reglaNegocio('DESCUENTO_INSUFICIENTE',
      `El descuento es ${descuento} %; el mínimo permitido es ${DESCUENTO_MINIMO} %.`,
      { precioFinalCentimos: `El descuento mínimo es ${DESCUENTO_MINIMO} %.` });
  }
  return p;
}

/** Valida los datos de un pedido (crear o modificar). */
function validarPedido(cuerpo, { esCreacion }) {
  exigirObjeto(cuerpo);
  const campos = {};
  const p = {};
  if (esCreacion) p.productoId = entero(campos, cuerpo, 'productoId', { min: 1, max: Number.MAX_SAFE_INTEGER });
  p.cantidad = entero(campos, cuerpo, 'cantidad', { min: 1, max: 10 });
  p.tipoEntrega = opcion(campos, cuerpo, 'tipoEntrega', TIPOS_ENTREGA);
  p.comentario = texto(campos, cuerpo, 'comentario', { min: 0, max: 200, requerido: false }) ?? '';
  const direccion = texto(campos, cuerpo, 'direccionEntrega', { min: 5, max: 150, requerido: false });
  if (p.tipoEntrega === 'DELIVERY' && !direccion && !campos.direccionEntrega) {
    campos.direccionEntrega = 'Es obligatoria para delivery.';
  }
  p.direccionEntrega = p.tipoEntrega === 'DELIVERY' ? direccion : null;
  if (Object.keys(campos).length) throw errores.validacion(campos);
  return p;
}

/** Paginación con límites para no devolver colecciones completas (RNF-06). */
function paginacion(query) {
  const pagina = Number.parseInt(query.pagina ?? '1', 10);
  const tamano = Number.parseInt(query.tamano ?? '20', 10);
  const campos = {};
  if (!Number.isInteger(pagina) || pagina < 1) campos.pagina = 'Debe ser un entero mayor o igual a 1.';
  if (!Number.isInteger(tamano) || tamano < 1 || tamano > 50) campos.tamano = 'Debe estar entre 1 y 50.';
  if (Object.keys(campos).length) throw errores.validacion(campos);
  return { pagina, tamano };
}

module.exports = {
  CATEGORIAS, DIETAS, TIPOS_ENTREGA, DESCUENTO_MINIMO,
  porcentajeDescuento, validarProducto, validarPedido, paginacion, calcularComisionYMontos,
};
