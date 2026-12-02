import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/resultado/app_error.dart';
import '../../core/resultado/resultado.dart';
import 'dto/error_respuesta_dto.dart';
import 'dto/json_utils.dart';

/// Lee el cuerpo de error estándar de la API: {"error":{"codigo","mensaje","campos"}}.
/// Si el cuerpo no tiene ese formato, conserva al menos el código HTTP.
ErrorHttp errorDesdeRespuesta(int status, Object? cuerpo) {
  final detalle = ErrorRespuestaDto.tryParse(cuerpo);
  return ErrorHttp(
    status: status,
    codigo: detalle?.codigo ?? 'HTTP_$status',
    mensaje: detalle?.mensaje ?? '',
    campos: detalle?.campos ?? const {},
  );
}

/// Traduce excepciones de Dio y de formato a [AppError].
AppError errorDesdeExcepcion(Object e) {
  if (e is DioException) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ErrorTiempoAgotado();
      case DioExceptionType.connectionError:
        return const ErrorSinConexion();
      case DioExceptionType.badResponse:
        return errorDesdeRespuesta(e.response?.statusCode ?? 0, e.response?.data);
      case DioExceptionType.badCertificate:
        return const ErrorDesconocido('Certificado no válido');
      case DioExceptionType.cancel:
        return const ErrorDesconocido('Operación cancelada');
      case DioExceptionType.unknown:
        final interno = e.error;
        if (interno is SocketException || interno is HttpException) {
          return const ErrorSinConexion();
        }
        if (interno is FormatException || interno is TypeError) {
          return const ErrorRespuestaInvalida();
        }
        return ErrorDesconocido(e.message);
    }
  }
  if (e is FormatException || e is TypeError || e is RespuestaIncompletaException) {
    return const ErrorRespuestaInvalida();
  }
  if (e is SocketException) return const ErrorSinConexion();
  return ErrorDesconocido(e.toString());
}

/// Ejecuta una llamada Retrofit y la convierte en [Resultado]:
/// 2xx -> Exito; 4xx/5xx -> Fallo(ErrorHttp); excepciones -> Fallo(SinConexion, TiempoAgotado...).
Future<Resultado<T>> llamar<D, T>(
  Future<D> Function() peticion,
  T Function(D dato) mapear,
) async {
  try {
    final cuerpo = await peticion();
    return Exito<T>(mapear(cuerpo));
  } catch (e) {
    return Fallo<T>(errorDesdeExcepcion(e));
  }
}

/// Variante para respuestas 204 sin cuerpo (DELETE, PUT de favoritos).
Future<Resultado<void>> llamarSinCuerpo(Future<void> Function() peticion) async {
  try {
    await peticion();
    return const Exito<void>(null);
  } catch (e) {
    return Fallo<void>(errorDesdeExcepcion(e));
  }
}
