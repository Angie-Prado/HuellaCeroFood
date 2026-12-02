import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';

class Coordenada extends Equatable {
  const Coordenada(this.latitud, this.longitud);

  final double latitud;
  final double longitud;

  @override
  List<Object?> get props => [latitud, longitud];
}

/// Estado del permiso de ubicación, ya combinado con el estado del GPS del teléfono.
enum EstadoPermisoUbicacion {
  /// Permiso concedido y GPS encendido.
  concedido,

  /// El usuario rechazó el permiso, pero se puede volver a pedir.
  denegado,

  /// El usuario marcó "No volver a preguntar": solo se arregla desde Ajustes.
  denegadoPermanente,

  /// Permiso concedido, pero el GPS del teléfono está apagado.
  servicioDeshabilitado,
}

/// Contrato de ubicación para los ViewModels. La implementación real usa `geolocator`.
abstract class ServicioUbicacion {
  /// Consulta el estado actual sin mostrar ningún diálogo.
  Future<EstadoPermisoUbicacion> estadoPermiso();

  /// Muestra el diálogo del sistema si todavía se puede pedir el permiso.
  Future<EstadoPermisoUbicacion> solicitarPermiso();

  /// Posición actual; `null` si no hay permiso, el GPS está apagado o se agotó el tiempo.
  Future<Coordenada?> ubicacionActual();

  Future<bool> abrirAjustesApp();

  Future<bool> abrirAjustesUbicacion();

  double distanciaMetros(Coordenada a, Coordenada b);
}

class ServicioUbicacionGeolocator implements ServicioUbicacion {
  EstadoPermisoUbicacion _traducir(LocationPermission permiso, bool gpsEncendido) {
    switch (permiso) {
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return EstadoPermisoUbicacion.denegado;
      case LocationPermission.deniedForever:
        return EstadoPermisoUbicacion.denegadoPermanente;
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return gpsEncendido
            ? EstadoPermisoUbicacion.concedido
            : EstadoPermisoUbicacion.servicioDeshabilitado;
    }
  }

  @override
  Future<EstadoPermisoUbicacion> estadoPermiso() async {
    final permiso = await Geolocator.checkPermission();
    final gps = await Geolocator.isLocationServiceEnabled();
    return _traducir(permiso, gps);
  }

  @override
  Future<EstadoPermisoUbicacion> solicitarPermiso() async {
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    final gps = await Geolocator.isLocationServiceEnabled();
    return _traducir(permiso, gps);
  }

  @override
  Future<Coordenada?> ubicacionActual() async {
    try {
      if (await estadoPermiso() != EstadoPermisoUbicacion.concedido) return null;
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 15));
      return Coordenada(posicion.latitude, posicion.longitude);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> abrirAjustesApp() => Geolocator.openAppSettings();

  @override
  Future<bool> abrirAjustesUbicacion() => Geolocator.openLocationSettings();

  @override
  double distanciaMetros(Coordenada a, Coordenada b) =>
      Geolocator.distanceBetween(a.latitud, a.longitud, b.latitud, b.longitud);
}
