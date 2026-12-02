import '../../../core/resultado/resultado.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/con_origen.dart';
import '../../../domain/catalogo/local.dart';
import '../../state/ui_state.dart';
import '../base_view_model.dart';
import 'mapa_ui_state.dart';

/// Comercios aliados sobre el mapa.
class MapaViewModel extends BaseViewModel {
  MapaViewModel(this._catalogo) {
    cargar();
  }

  final CatalogoRepositorio _catalogo;
  MapaUiState _estado = const MapaUiState();

  MapaUiState get estado => _estado;

  Future<void> cargar() async {
    _estado = _estado.copyWith(locales: const UiCargando<List<Local>>());
    notifyListeners();
    final r = await _catalogo.locales();
    if (liberado) return;
    switch (r) {
      case Exito<ConOrigen<List<Local>>>(:final datos):
        final conUbicacion = datos.datos.where((l) => l.tieneUbicacion).toList();
        _estado = _estado.copyWith(
          locales: conUbicacion.isEmpty
              ? UiVacio<List<Local>>(desdeCache: datos.desdeCache)
              : UiExito<List<Local>>(conUbicacion, desdeCache: datos.desdeCache),
        );
      case Fallo<ConOrigen<List<Local>>>(:final error):
        _estado = _estado.copyWith(locales: UiError<List<Local>>(error));
    }
    notifyListeners();
  }

  void seleccionar(int? id) {
    _estado = _estado.copyWith(seleccionadoId: id == _estado.seleccionadoId ? null : id);
    notifyListeners();
  }
}
