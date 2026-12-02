import '../../../domain/catalogo/local.dart';
import '../../state/aviso.dart';
import '../../state/ui_state.dart';

class MapaUiState {
  const MapaUiState({
    this.locales = const UiCargando<List<Local>>(),
    this.seleccionadoId,
  });

  /// Solo locales con coordenadas.
  final UiState<List<Local>> locales;
  final int? seleccionadoId;

  Local? get seleccionado {
    final c = locales;
    if (c is! UiExito<List<Local>> || seleccionadoId == null) return null;
    for (final l in c.datos) {
      if (l.id == seleccionadoId) return l;
    }
    return null;
  }

  MapaUiState copyWith({UiState<List<Local>>? locales, Object? seleccionadoId = sinCambio}) =>
      MapaUiState(
        locales: locales ?? this.locales,
        seleccionadoId:
            identical(seleccionadoId, sinCambio) ? this.seleccionadoId : seleccionadoId as int?,
      );
}
