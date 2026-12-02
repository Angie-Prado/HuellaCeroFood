import 'dart:async';

import '../../../core/resultado/resultado.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/con_origen.dart';
import '../../../data/repository/favoritos_repositorio.dart';
import '../../../domain/catalogo/local.dart';
import '../../state/ui_state.dart';
import '../base_view_model.dart';

/// Locales marcados como favoritos (los ids vienen de sqflite/servidor, los datos del catálogo de locales).
class FavoritosViewModel extends BaseViewModel {
  FavoritosViewModel(this._favoritos, this._catalogo) {
    _suscripcion = _favoritos.favoritos.listen((ids) {
      _ids = ids;
      _recalcular();
    });
    _favoritos.refrescar();
    _cargarLocales();
  }

  final FavoritosRepositorio _favoritos;
  final CatalogoRepositorio _catalogo;
  late final StreamSubscription<Set<int>> _suscripcion;

  Set<int>? _ids;
  UiState<List<Local>> _locales = const UiCargando<List<Local>>();
  UiState<List<Local>> _estado = const UiCargando<List<Local>>();

  /// Locales favoritos listos para mostrar.
  UiState<List<Local>> get estado => _estado;

  Future<void> reintentar() async {
    _locales = const UiCargando<List<Local>>();
    _recalcular();
    await _favoritos.refrescar();
    await _cargarLocales();
  }

  Future<void> _cargarLocales() async {
    final r = await _catalogo.locales();
    if (liberado) return;
    switch (r) {
      case Exito<ConOrigen<List<Local>>>(:final datos):
        _locales = UiExito<List<Local>>(datos.datos, desdeCache: datos.desdeCache);
      case Fallo<ConOrigen<List<Local>>>(:final error):
        _locales = UiError<List<Local>>(error);
    }
    _recalcular();
  }

  void _recalcular() {
    final ids = _ids;
    final locales = _locales;
    _estado = switch (locales) {
      UiCargando<List<Local>>() => const UiCargando<List<Local>>(),
      UiError<List<Local>>(:final error) => UiError<List<Local>>(error),
      UiVacio<List<Local>>(:final desdeCache) => UiVacio<List<Local>>(desdeCache: desdeCache),
      UiExito<List<Local>>(:final datos, :final desdeCache) => ids == null
          ? const UiCargando<List<Local>>()
          : () {
              final favoritos = datos.where((l) => ids.contains(l.id)).toList();
              return favoritos.isEmpty
                  ? UiVacio<List<Local>>(desdeCache: desdeCache)
                  : UiExito<List<Local>>(favoritos, desdeCache: desdeCache);
            }(),
    };
    notifyListeners();
  }

  Future<void> quitar(int localId) async {
    final r = await _favoritos.alternar(localId);
    switch (r) {
      case Exito<bool>(:final datos):
        if (!datos) emitirAviso('Sin conexión: el cambio se guardará cuando vuelvas a conectarte.');
      case Fallo<bool>(:final error):
        emitirAviso(error.mensajeUsuario, esError: true);
    }
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}
