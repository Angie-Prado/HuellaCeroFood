import '../../../core/reglas/reglas.dart';
import '../../../core/resultado/app_error.dart';
import '../../../core/resultado/resultado.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/comercio_repositorio.dart';
import '../../../data/repository/con_origen.dart';
import '../../../data/repository/fotos_repositorio.dart';
import '../../../domain/catalogo/local.dart';
import '../../../domain/catalogo/producto.dart';
import '../../../domain/comercio/producto_entrada.dart';
import '../../state/ui_state.dart';
import '../base_view_model.dart';
import 'comercio_ui_state.dart';

/// Panel del comercio: CRUD de productos contra la API REST y fotos en Firebase Storage.
class ComercioViewModel extends BaseViewModel {
  ComercioViewModel(this._comercio, this._catalogo, this._fotos) {
    cargarLocales();
  }

  final ComercioRepositorio _comercio;
  final CatalogoRepositorio _catalogo;
  final FotosRepositorio _fotos;

  ComercioUiState _estado = const ComercioUiState();
  int _generacion = 0;

  ComercioUiState get estado => _estado;

  Future<void> cargarLocales() async {
    _estado = _estado.copyWith(locales: const UiCargando<List<Local>>());
    notifyListeners();
    final r = await _catalogo.locales();
    if (liberado) return;
    switch (r) {
      case Exito<ConOrigen<List<Local>>>(:final datos):
        final lista = datos.datos;
        _estado = _estado.copyWith(
          locales: lista.isEmpty
              ? UiVacio<List<Local>>(desdeCache: datos.desdeCache)
              : UiExito<List<Local>>(lista, desdeCache: datos.desdeCache),
        );
        notifyListeners();
        if (lista.isNotEmpty) {
          final id = lista.any((l) => l.id == _estado.localId) ? _estado.localId! : lista.first.id;
          await seleccionarLocal(id);
        }
      case Fallo<ConOrigen<List<Local>>>(:final error):
        _estado = _estado.copyWith(locales: UiError<List<Local>>(error));
        notifyListeners();
    }
  }

  Future<void> seleccionarLocal(int id) async {
    _estado = _estado.copyWith(localId: id);
    notifyListeners();
    await cargarProductos();
  }

  Future<void> cargarProductos() async {
    final localId = _estado.localId;
    if (localId == null) return;
    final mia = ++_generacion;
    _estado = _estado.copyWith(productos: const UiCargando<List<Producto>>());
    notifyListeners();

    final r = await _comercio.productos(localId);
    if (mia != _generacion || liberado) return;
    switch (r) {
      case Exito<ConOrigen<List<Producto>>>(:final datos):
        _estado = _estado.copyWith(
          productos: datos.datos.isEmpty
              ? UiVacio<List<Producto>>(desdeCache: datos.desdeCache)
              : UiExito<List<Producto>>(datos.datos, desdeCache: datos.desdeCache),
        );
        notifyListeners();
        _cargarFotos(datos.datos);
      case Fallo<ConOrigen<List<Producto>>>(:final error):
        _estado = _estado.copyWith(productos: UiError<List<Producto>>(error));
        notifyListeners();
    }
  }

  void _cargarFotos(List<Producto> productos) {
    _fotos.urlsDe(productos.map((p) => p.id)).then((urls) {
      if (liberado || urls.isEmpty) return;
      _estado = _estado.copyWith(fotos: {..._estado.fotos, ...urls});
      notifyListeners();
    });
  }

  // ---- Formulario ----

  void nuevo() {
    _estado = _estado.copyWith(edicion: const EdicionProducto());
    notifyListeners();
  }

  void editar(Producto p) {
    _estado = _estado.copyWith(
      edicion: EdicionProducto(
        producto: p,
        fotoActualUrl: _estado.fotos[p.id],
        formulario: FormularioProducto(
          nombre: p.nombre,
          descripcion: p.descripcion,
          categoria: p.categoria,
          dieta: p.dieta,
          precioOriginal: (p.precioOriginalCentimos / 100).toStringAsFixed(2),
          precioFinal: (p.precioFinalCentimos / 100).toStringAsFixed(2),
          stock: '${p.stock}',
          peso: '${p.pesoGramos}',
        ),
      ),
    );
    notifyListeners();
  }

  void cerrarEdicion() {
    _estado = _estado.copyWith(edicion: null);
    notifyListeners();
  }

  /// Aplica [cambio] al formulario y quita el error de [campo].
  void cambiarFormulario(String campo, FormularioProducto Function(FormularioProducto f) cambio) {
    final e = _estado.edicion;
    if (e == null) return;
    _estado = _estado.copyWith(
      edicion: e.copyWith(
        formulario: cambio(e.formulario),
        errores: {...e.errores}..remove(campo),
      ),
    );
    notifyListeners();
  }

  void seleccionarFoto(String ruta) {
    final e = _estado.edicion;
    if (e == null) return;
    _estado = _estado.copyWith(edicion: e.copyWith(rutaFoto: ruta, quitarFoto: false));
    notifyListeners();
  }

  void quitarFoto() {
    final e = _estado.edicion;
    if (e == null) return;
    _estado = _estado.copyWith(edicion: e.copyWith(rutaFoto: null, quitarFoto: true));
    notifyListeners();
  }

  /// Crea o actualiza el producto y, si hay foto nueva, la sube a Firebase Storage.
  /// Devuelve `true` si el producto quedó guardado.
  Future<bool> guardar() async {
    final e = _estado.edicion;
    final localId = _estado.localId;
    if (e == null || localId == null || e.guardando) return false;

    final v = Reglas.validarProducto(e.formulario, esCreacion: e.esCreacion);
    if (!v.esValido) {
      _estado = _estado.copyWith(edicion: e.copyWith(errores: v.errores));
      notifyListeners();
      return false;
    }

    _estado = _estado.copyWith(edicion: e.copyWith(guardando: true, errores: const {}));
    notifyListeners();

    final ProductoEntrada entrada = v.valor!;
    final existente = e.producto;
    final r = existente == null
        ? await _comercio.crear(localId, entrada)
        : await _comercio.actualizar(localId, existente.id, entrada);
    if (liberado) return false;

    switch (r) {
      case Fallo<Producto>(:final error):
        var errores = e.errores;
        if (error is ErrorHttp && error.campos.isNotEmpty) {
          errores = Reglas.camposServidorAFormulario(error.campos);
        }
        _estado = _estado.copyWith(edicion: e.copyWith(guardando: false, errores: errores));
        notifyListeners();
        emitirAviso(error.mensajeUsuario, esError: true);
        return false;
      case Exito<Producto>(:final datos):
        var avisoFoto = false;
        if (e.rutaFoto != null) {
          final f = await _fotos.subir(rutaArchivo: e.rutaFoto!, localId: localId, productoId: datos.id);
          if (liberado) return true;
          if (f is Exito<String>) {
            _estado = _estado.copyWith(fotos: {..._estado.fotos, datos.id: f.datos});
          } else {
            avisoFoto = true;
          }
        } else if (e.quitarFoto && existente != null) {
          await _fotos.eliminar(existente.id);
          if (liberado) return true;
          _estado = _estado.copyWith(fotos: {..._estado.fotos}..remove(existente.id));
        }
        _estado = _estado.copyWith(edicion: null);
        notifyListeners();
        emitirAviso(
          avisoFoto
              ? 'Producto guardado, pero no se pudo subir la foto. Edítalo para reintentar.'
              : (existente == null ? 'Producto publicado.' : 'Producto actualizado.'),
          esError: avisoFoto,
        );
        await cargarProductos();
        return true;
    }
  }

  Future<void> retirar(Producto p) async {
    final localId = _estado.localId;
    if (localId == null || _estado.retirandoId != null) return;
    _estado = _estado.copyWith(retirandoId: p.id);
    notifyListeners();
    final r = await _comercio.eliminar(localId, p.id);
    if (liberado) return;
    _estado = _estado.copyWith(retirandoId: null);
    switch (r) {
      case Exito<void>():
        await _fotos.eliminar(p.id); // Mejor esfuerzo: no lanza errores.
        emitirAviso('Producto retirado.');
        notifyListeners();
        await cargarProductos();
      case Fallo<void>(:final error):
        notifyListeners();
        emitirAviso(error.mensajeUsuario, esError: true);
    }
  }
}
