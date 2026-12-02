import 'dart:async';

import '../../core/conectividad/observador_conectividad.dart';
import '../../data/repository/favoritos_repositorio.dart';
import 'base_view_model.dart';

/// Estado global de la app: conexión (para el aviso "Sin conexión") y envío de los
/// favoritos que quedaron pendientes mientras no había red (sincronización diferida).
class PrincipalViewModel extends BaseViewModel {
  PrincipalViewModel(ObservadorConectividad conectividad, this._favoritos)
      : _conectado = conectividad.conectado {
    if (_conectado) _favoritos.sincronizarPendientes();
    _suscripcion = conectividad.cambios.listen((conectado) {
      _conectado = conectado;
      notifyListeners();
      if (conectado) _favoritos.sincronizarPendientes();
    });
  }

  final FavoritosRepositorio _favoritos;
  late final StreamSubscription<bool> _suscripcion;
  bool _conectado;

  bool get conectado => _conectado;

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}
