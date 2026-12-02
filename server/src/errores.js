'use strict';

/**
 * Error de la API con código HTTP y código de negocio estable.
 * La app Android traduce `codigo` a mensajes para el usuario.
 */
class ApiError extends Error {
  constructor(status, codigo, mensaje, campos) {
    super(mensaje);
    this.status = status;
    this.codigo = codigo;
    this.campos = campos;
  }
}

const errores = {
  validacion: (campos) =>
    new ApiError(400, 'VALIDACION', 'Hay datos incompletos o con formato inválido.', campos),
  noAutenticado: (cabecera) =>
    new ApiError(401, 'NO_AUTENTICADO', `Falta la cabecera ${cabecera}.`),
  prohibido: (mensaje) => new ApiError(403, 'PROHIBIDO', mensaje),
  noEncontrado: (recurso) => new ApiError(404, 'NO_ENCONTRADO', `${recurso} no existe.`),
  conflicto: (codigo, mensaje) => new ApiError(409, codigo, mensaje),
  reglaNegocio: (codigo, mensaje, campos) => new ApiError(422, codigo, mensaje, campos),
};

function cuerpoError(err) {
  const error = { codigo: err.codigo, mensaje: err.message };
  if (err.campos) error.campos = err.campos;
  return { error };
}

module.exports = { ApiError, errores, cuerpoError };
