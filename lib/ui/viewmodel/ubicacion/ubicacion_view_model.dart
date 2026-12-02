import '../../../core/ubicacion/servicio_ubicacion.dart';
import '../base_view_model.dart';

class UbicacionUiState {
  const UbicacionUiState({this.permiso, this.posicion, this.cargando = false});

  /// null mientras todavía no se consultó el permiso.
  final EstadoPermisoUbicacion? permiso;
  final Coordenada? posicion;
  final bool cargando;

  bool get concedido => permiso == EstadoPermisoUbicacion.concedido;
}

/// Permiso de ubicación (geolocator) y posición del dispositivo. Lo usan el mapa de comercios
/// y la tarjeta "Ubicación del establecimiento". La UI decide qué mostrar según [UbicacionUiState.permiso].
class UbicacionViewModel extends BaseViewModel {
  UbicacionViewModel(this._servicio);

  final ServicioUbicacion _servicio;
  UbicacionUiState _estado = const UbicacionUiState();

  UbicacionUiState get estado => _estado;

  /// Pide el permiso si todavía se puede pedir y obtiene la posición si quedó concedido.
  /// También sirve para "Reintentar" y al volver de Ajustes.
  Future<void> actualizar() async {
    if (_estado.cargando) return;
    _estado = UbicacionUiState(permiso: _estado.permiso, posicion: _estado.posicion, cargando: true);
    notifyListeners();

    final permiso = await _servicio.solicitarPermiso();
    final posicion = permiso == EstadoPermisoUbicacion.concedido
        ? await _servicio.ubicacionActual()
        : null;
    if (liberado) return;

    _estado = UbicacionUiState(permiso: permiso, posicion: posicion ?? _estado.posicion);
    notifyListeners();
  }

  /// "No volver a preguntar": solo el usuario puede cambiarlo desde Ajustes de la app.
  Future<void> abrirAjustesApp() => _servicio.abrirAjustesApp();

  /// El GPS del teléfono está apagado.
  Future<void> abrirAjustesUbicacion() => _servicio.abrirAjustesUbicacion();

  /// Distancia en metros desde el dispositivo hasta un punto; null si no se conoce la posición.
  double? distanciaMetrosA(double latitud, double longitud) {
    final origen = _estado.posicion;
    if (origen == null) return null;
    return _servicio.distanciaMetros(origen, Coordenada(latitud, longitud));
  }
}
