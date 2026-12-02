import 'dart:async';

import '../../../core/conectividad/observador_conectividad.dart';
import '../../../core/resultado/resultado.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/fotos_repositorio.dart';
import '../../../domain/catalogo/filtro_catalogo.dart';
import '../../../domain/catalogo/pagina_productos.dart';
import '../../../domain/catalogo/producto.dart';
import '../../../domain/origen.dart';
import '../../state/ui_state.dart';
import '../base_view_model.dart';
import 'catalogo_ui_state.dart';

/// Catálogo de productos. Carga paginada desde el servidor, filtros por categoría y dieta,
/// y copia local (sqflite) cuando no hay conexión.
class CatalogoViewModel extends BaseViewModel {
  CatalogoViewModel(
    this._repositorio,
    this._fotos,
    ObservadorConectividad conectividad, {
    FiltroCatalogo filtroInicial = const FiltroCatalogo(),
  }) : _estado = CatalogoUiState(filtro: filtroInicial) {
    _cargar();
    // Al recuperar la conexión, se reemplaza la copia local por datos actuales.
    _suscripcion = conectividad.cambios.where((conectado) => conectado).listen((_) {
      final c = _estado.contenido;
      final desactualizado = c is UiError ||
          (c is UiExito && (c as UiExito).desdeCache) ||
          (c is UiVacio && (c as UiVacio).desdeCache);
      if (desactualizado) _cargar(refresco: true);
    });
  }

  final CatalogoRepositorio _repositorio;
  final FotosRepositorio _fotos;
  late final StreamSubscription<bool> _suscripcion;

  CatalogoUiState _estado;

  /// Cada carga nueva invalida las anteriores que sigan en curso.
  int _generacion = 0;

  CatalogoUiState get estado => _estado;

  void seleccionarCategoria(String? categoria) {
    if (categoria == _estado.filtro.categoria) return;
    _estado = _estado.copyWith(filtro: _estado.filtro.conCategoria(categoria));
    _cargar();
  }

  void seleccionarDieta(String? dieta) {
    if (dieta == _estado.filtro.dieta) return;
    _estado = _estado.copyWith(filtro: _estado.filtro.conDieta(dieta));
    _cargar();
  }

  Future<void> reintentar() => _cargar();

  Future<void> refrescar() => _cargar(refresco: true);

  /// Carga la página 1 con el filtro actual. Descarta el resultado de una carga anterior en curso.
  Future<void> _cargar({bool refresco = false}) async {
    final mia = ++_generacion;
    final previo = _estado.contenido;
    _estado = _estado.copyWith(
      contenido: refresco && previo is UiExito<List<Producto>>
          ? previo
          : const UiCargando<List<Producto>>(),
      refrescando: refresco,
      cargandoMas: false,
      errorPaginacion: null,
    );
    notifyListeners();

    final r = await _repositorio.catalogo(_estado.filtro, 1);
    if (mia != _generacion || liberado) return;

    switch (r) {
      case Exito<PaginaProductos>(:final datos):
        final cache = datos.origen == Origen.cache;
        _estado = _estado.copyWith(
          contenido: datos.items.isEmpty
              ? UiVacio<List<Producto>>(desdeCache: cache)
              : UiExito<List<Producto>>(datos.items, desdeCache: cache),
          total: datos.total,
          pagina: datos.pagina,
          hayMas: datos.hayMas,
          refrescando: false,
        );
        _cargarFotos(datos.items);
      case Fallo<PaginaProductos>(:final error):
        // Si un refresco falla, se conserva lo que el usuario ya estaba viendo.
        if (refresco && _estado.contenido is UiExito<List<Producto>>) {
          _estado = _estado.copyWith(refrescando: false, errorPaginacion: error.mensajeUsuario);
        } else {
          _estado = _estado.copyWith(
            contenido: UiError<List<Producto>>(error),
            hayMas: false,
            refrescando: false,
          );
        }
    }
    notifyListeners();
  }

  /// Pide la página siguiente y la agrega al final (paginación).
  Future<void> cargarMas() async {
    final actual = _estado;
    final c = actual.contenido;
    if (c is! UiExito<List<Producto>> || !actual.hayMas || actual.cargandoMas) return;

    final mia = _generacion;
    _estado = actual.copyWith(cargandoMas: true, errorPaginacion: null);
    notifyListeners();

    final r = await _repositorio.catalogo(actual.filtro, actual.pagina + 1);
    if (mia != _generacion || liberado) return;

    switch (r) {
      case Exito<PaginaProductos>(:final datos):
        final ids = c.datos.map((p) => p.id).toSet();
        final nuevos = [...c.datos, ...datos.items.where((p) => !ids.contains(p.id))];
        _estado = _estado.copyWith(
          contenido: UiExito<List<Producto>>(nuevos),
          pagina: datos.pagina,
          hayMas: datos.hayMas,
          total: datos.total,
          cargandoMas: false,
        );
        _cargarFotos(datos.items);
      case Fallo<PaginaProductos>(:final error):
        _estado = _estado.copyWith(cargandoMas: false, errorPaginacion: error.mensajeUsuario);
    }
    notifyListeners();
  }

  /// Las fotos de Firebase son opcionales: llegan después y no bloquean la lista.
  void _cargarFotos(List<Producto> productos) {
    _fotos.urlsDe(productos.map((p) => p.id)).then((urls) {
      if (liberado || urls.isEmpty) return;
      _estado = _estado.copyWith(fotos: {..._estado.fotos, ...urls});
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}
