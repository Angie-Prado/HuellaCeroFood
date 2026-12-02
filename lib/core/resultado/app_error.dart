/// Error de la aplicación, independiente de Dio o Firebase.
/// La UI solo conoce estos tipos y sus mensajes.
sealed class AppError {
  const AppError();

  /// Errores que se pueden resolver reintentando cuando vuelva la conexión.
  bool get esDeRed => this is ErrorSinConexion || this is ErrorTiempoAgotado;

  /// Mensaje claro para el usuario, sin términos técnicos.
  String get mensajeUsuario => switch (this) {
        ErrorSinConexion() =>
          'No hay conexión con el servidor. Revisa tu internet e inténtalo de nuevo.',
        ErrorTiempoAgotado() =>
          'El servidor tardó demasiado en responder. Inténtalo de nuevo.',
        ErrorRespuestaInvalida() =>
          'Recibimos una respuesta inesperada del servidor.',
        ErrorDesconocido() => 'Ocurrió un error inesperado. Inténtalo de nuevo.',
        ErrorAutenticacion(:final mensaje) => mensaje,
        ErrorHttp(:final status, :final mensaje) => status >= 500
            ? 'El servidor tuvo un problema. Inténtalo en unos minutos.'
            : mensaje.isNotEmpty
                ? mensaje
                : 'No se pudo completar la operación (código $status).',
      };
}

/// No hay red o el servidor no es alcanzable.
final class ErrorSinConexion extends AppError {
  const ErrorSinConexion();
}

/// El servidor no respondió dentro del tiempo límite.
final class ErrorTiempoAgotado extends AppError {
  const ErrorTiempoAgotado();
}

/// El servidor respondió con un código HTTP de error y el cuerpo estándar de la API.
final class ErrorHttp extends AppError {
  const ErrorHttp({
    required this.status,
    required this.codigo,
    required this.mensaje,
    this.campos = const {},
  });

  final int status;
  final String codigo;
  final String mensaje;
  final Map<String, String> campos;
}

/// La respuesta no tiene el formato esperado.
final class ErrorRespuestaInvalida extends AppError {
  const ErrorRespuestaInvalida();
}

/// Error de Firebase Authentication con mensaje ya traducido al español.
final class ErrorAutenticacion extends AppError {
  const ErrorAutenticacion(this.mensaje);

  final String mensaje;
}

final class ErrorDesconocido extends AppError {
  const ErrorDesconocido([this.detalle]);

  final String? detalle;
}
