import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Estado de la conexión a internet. [cambios] solo emite cuando el estado cambia,
/// así los ViewModels pueden recargar al recuperar la red sin tratar el valor inicial.
abstract class ObservadorConectividad {
  bool get conectado;

  Stream<bool> get cambios;
}

/// Implementación con `connectivity_plus`.
class ObservadorConectividadPlus implements ObservadorConectividad {
  ObservadorConectividadPlus({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _connectivity.checkConnectivity().then(_actualizar).catchError((_) {});
    _suscripcion = _connectivity.onConnectivityChanged.listen(_actualizar);
  }

  final Connectivity _connectivity;
  final StreamController<bool> _controlador = StreamController<bool>.broadcast();
  late final StreamSubscription<List<ConnectivityResult>> _suscripcion;
  bool _conectado = true;

  @override
  bool get conectado => _conectado;

  @override
  Stream<bool> get cambios => _controlador.stream;

  void _actualizar(List<ConnectivityResult> resultados) {
    final ahora = resultados.any((r) => r != ConnectivityResult.none);
    if (ahora == _conectado) return;
    _conectado = ahora;
    _controlador.add(ahora);
  }

  Future<void> cerrar() async {
    await _suscripcion.cancel();
    await _controlador.close();
  }
}
