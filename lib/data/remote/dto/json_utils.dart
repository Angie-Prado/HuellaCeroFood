/// Lectura tolerante de JSON: un campo ausente o con otro tipo devuelve null
/// y el mapeador decide si es obligatorio (RespuestaIncompletaException) o tiene valor por defecto.
int? jsonInt(Object? valor) => valor is num ? valor.toInt() : null;

double? jsonDouble(Object? valor) => valor is num ? valor.toDouble() : null;

String? jsonString(Object? valor) => valor is String ? valor : null;

/// Se lanza cuando falta un campo obligatorio en la respuesta del servidor.
class RespuestaIncompletaException implements Exception {
  RespuestaIncompletaException(this.campo);

  final String campo;

  @override
  String toString() => 'La respuesta no incluye el campo obligatorio "$campo".';
}
