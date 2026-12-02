import 'package:dio/dio.dart';

/// Entrega el ID token vigente de Firebase (o null si no hay sesión).
typedef ProveedorToken = Future<String?> Function();

/// Construye el cliente HTTP (Dio) con tiempos de espera y la identificación del usuario.
Dio crearDio({
  required String urlBase,
  required ProveedorToken obtenerToken,
  bool registrarTrafico = false,
  Duration tiempoLectura = const Duration(seconds: 15),
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: urlBase.endsWith('/') ? urlBase : '$urlBase/',
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: tiempoLectura,
      headers: {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          final token = await obtenerToken();
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
        } catch (_) {
          // Sin token la petición sigue; el servidor responderá 401 si lo exige.
        }
        handler.next(options);
      },
    ),
  );

  // Solo en depuración; nunca se registran datos en producción.
  if (registrarTrafico) {
    dio.interceptors.add(LogInterceptor(requestBody: false, responseBody: false));
  }
  return dio;
}
