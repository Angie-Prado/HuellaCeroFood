/// Configuración global de la app.
class AppConfig {
  AppConfig._();

  static const String nombreApp = 'HuellaCero Food';
  static const String lema = 'RESCATE DE ALIMENTOS EXCEDENTES';

  /// URL del servidor REST (carpeta `server/` del proyecto original).
  /// - Emulador de Android: 10.0.2.2 es el localhost de tu computadora.
  /// - Teléfono físico: ejecuta con
  ///   `flutter run --dart-define=API_BASE_URL=http://localhost:8080/api/v1/`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api/v1/',
  );

  static const int tamanoPagina = 20;

  /// Coordenadas por defecto del mapa (Trujillo, Perú).
  static const double latitudPorDefecto = -8.1116;
  static const double longitudPorDefecto = -79.0287;
}
