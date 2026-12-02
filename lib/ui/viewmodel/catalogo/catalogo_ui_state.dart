import '../../../domain/catalogo/filtro_catalogo.dart';
import '../../../domain/catalogo/producto.dart';
import '../../state/aviso.dart';
import '../../state/ui_state.dart';

class CatalogoUiState {
  const CatalogoUiState({
    this.filtro = const FiltroCatalogo(),
    this.contenido = const UiCargando<List<Producto>>(),
    this.total = 0,
    this.pagina = 0,
    this.hayMas = false,
    this.cargandoMas = false,
    this.refrescando = false,
    this.errorPaginacion,
    this.fotos = const {},
  });

  final FiltroCatalogo filtro;
  final UiState<List<Producto>> contenido;
  final int total;
  final int pagina;
  final bool hayMas;
  final bool cargandoMas;
  final bool refrescando;

  /// Error al pedir la página siguiente; la lista ya cargada se conserva.
  final String? errorPaginacion;

  /// URL de la foto (Firebase Storage) por id de producto. Si falta, se usa la foto de referencia.
  final Map<int, String> fotos;

  CatalogoUiState copyWith({
    FiltroCatalogo? filtro,
    UiState<List<Producto>>? contenido,
    int? total,
    int? pagina,
    bool? hayMas,
    bool? cargandoMas,
    bool? refrescando,
    Object? errorPaginacion = sinCambio,
    Map<int, String>? fotos,
  }) =>
      CatalogoUiState(
        filtro: filtro ?? this.filtro,
        contenido: contenido ?? this.contenido,
        total: total ?? this.total,
        pagina: pagina ?? this.pagina,
        hayMas: hayMas ?? this.hayMas,
        cargandoMas: cargandoMas ?? this.cargandoMas,
        refrescando: refrescando ?? this.refrescando,
        errorPaginacion:
            identical(errorPaginacion, sinCambio) ? this.errorPaginacion : errorPaginacion as String?,
        fotos: fotos ?? this.fotos,
      );
}
