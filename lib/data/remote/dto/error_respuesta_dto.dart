import 'json_utils.dart';

/// Cuerpo de error estándar de la API: {"error": {"codigo", "mensaje", "campos"}}.
class ErrorRespuestaDto {
  const ErrorRespuestaDto({this.codigo, this.mensaje, this.campos});

  /// Devuelve null si [json] no tiene el formato esperado.
  static ErrorRespuestaDto? tryParse(Object? json) {
    if (json is! Map) return null;
    final error = json['error'];
    if (error is! Map) return null;
    final camposCrudos = error['campos'];
    final campos = <String, String>{};
    if (camposCrudos is Map) {
      camposCrudos.forEach((k, v) {
        if (k is String && v is String) campos[k] = v;
      });
    }
    return ErrorRespuestaDto(
      codigo: jsonString(error['codigo']),
      mensaje: jsonString(error['mensaje']),
      campos: campos,
    );
  }

  final String? codigo;
  final String? mensaje;
  final Map<String, String>? campos;
}
