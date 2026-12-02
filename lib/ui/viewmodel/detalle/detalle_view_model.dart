import 'dart:async';

import '../../../core/reglas/reglas.dart';
import '../../../core/resultado/app_error.dart';
import '../../../core/resultado/resultado.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/con_origen.dart';
import '../../../data/repository/favoritos_repositorio.dart';
import '../../../data/repository/fotos_repositorio.dart';
import '../../../data/repository/pedidos_repositorio.dart';
import '../../../domain/catalogo/producto.dart';
import '../../../domain/pedidos/pedido.dart';
import '../../../domain/pedidos/tipo_entrega.dart';
import '../../state/ui_state.dart';
import '../base_view_model.dart';
import '../pedidos/formulario_pedido.dart';
import 'detalle_ui_state.dart';

/// Detalle de producto y reserva.
class DetalleViewModel extends BaseViewModel {
  DetalleViewModel(
    this._productoId,
    this._catalogo,
    this._pedidos,
    this._favoritos,
    this._fotos,
  ) {
    _cargar();
    _suscripcionFavoritos = _favoritos.favoritos.listen((ids) {
      _idsFavoritos = ids;
      _actualizarFavorito();
    });
  }

  final int _productoId;
  final CatalogoRepositorio _catalogo;
  final PedidosRepositorio _pedidos;
  final FavoritosRepositorio _favoritos;
  final FotosRepositorio _fotos;

  late final StreamSubscription<Set<int>> _suscripcionFavoritos;
  final StreamController<int> _pedidoCreado = StreamController<int>.broadcast();

  DetalleUiState _estado = const DetalleUiState();
  Set<int> _idsFavoritos = const {};
  int? _localId;

  DetalleUiState get estado => _estado;

  /// Emite el id del pedido creado para que la pantalla vuelva a "Pedidos".
  Stream<int> get pedidoCreado => _pedidoCreado.stream;

  Future<void> reintentar() => _cargar();

  void _actualizarFavorito() {
    final local = _localId;
    final esFavorito = local != null && _idsFavoritos.contains(local);
    if (esFavorito == _estado.esFavorito) return;
    _estado = _estado.copyWith(esFavorito: esFavorito);
    notifyListeners();
  }

  Future<void> _cargar({bool mantenerFormulario = false}) async {
    if (!mantenerFormulario) {
      _estado = _estado.copyWith(producto: const UiCargando<Producto>());
      notifyListeners();
    }
    final r = await _catalogo.producto(_productoId);
    if (liberado) return;

    switch (r) {
      case Exito<ConOrigen<Producto>>(:final datos):
        final p = datos.datos;
        _localId = p.localId;
        final tope = p.stock < Reglas.cantidadMaxima ? p.stock : Reglas.cantidadMaxima;
        final cantidad = _estado.formulario.cantidad.clamp(1, tope < 1 ? 1 : tope).toInt();
        _estado = _estado.copyWith(
          producto: UiExito<Producto>(p, desdeCache: datos.desdeCache),
          formulario: _estado.formulario.copyWith(cantidad: cantidad),
        );
        notifyListeners();
        _actualizarFavorito();
        _cargarFoto(p.id);
      case Fallo<ConOrigen<Producto>>(:final error):
        _estado = _estado.copyWith(producto: UiError<Producto>(error));
        notifyListeners();
    }
  }

  void _cargarFoto(int id) {
    _fotos.urlsDe([id]).then((urls) {
      if (liberado) return;
      final url = urls[id];
      if (url == null || url == _estado.fotoUrl) return;
      _estado = _estado.copyWith(fotoUrl: url);
      notifyListeners();
    });
  }

  void cambiarCantidad(int cantidad) => _editar((f) => f.copyWith(cantidad: cantidad).sinError('cantidad'));

  void cambiarTipoEntrega(TipoEntrega tipo) =>
      _editar((f) => f.copyWith(tipoEntrega: tipo).sinError('direccion'));

  void cambiarDireccion(String texto) =>
      _editar((f) => f.copyWith(direccion: texto).sinError('direccion'));

  void cambiarComentario(String texto) =>
      _editar((f) => f.copyWith(comentario: texto).sinError('comentario'));

  void _editar(FormularioPedido Function(FormularioPedido f) cambio) {
    _estado = _estado.copyWith(formulario: cambio(_estado.formulario));
    notifyListeners();
  }

  Future<void> alternarFavorito() async {
    final id = _localId;
    if (id == null) return;
    final r = await _favoritos.alternar(id);
    switch (r) {
      case Exito<bool>(:final datos):
        if (!datos) emitirAviso('Sin conexión: el cambio se guardará cuando vuelvas a conectarte.');
      case Fallo<bool>(:final error):
        emitirAviso(error.mensajeUsuario, esError: true);
    }
  }

  /// Reserva el producto: valida en el cliente y confirma el stock en el servidor.
  Future<void> reservar() async {
    final e = _estado;
    final contenido = e.producto;
    if (contenido is! UiExito<Producto> || e.enviando) return;
    final producto = contenido.datos;
    final f = e.formulario;

    final v = Reglas.validarPedido(
      cantidad: f.cantidad,
      tipoEntrega: f.tipoEntrega,
      direccion: f.direccion,
      comentario: f.comentario,
      stockDisponible: producto.stock,
    );
    if (!v.esValido) {
      _estado = e.copyWith(formulario: f.copyWith(errores: v.errores));
      notifyListeners();
      return;
    }

    _estado = e.copyWith(enviando: true);
    notifyListeners();
    final r = await _pedidos.crear(producto.id, v.valor!);
    if (liberado) return;
    _estado = _estado.copyWith(enviando: false);

    switch (r) {
      case Exito<Pedido>(:final datos):
        _estado = _estado.copyWith(formulario: const FormularioPedido());
        notifyListeners();
        emitirAviso('Pedido reservado. Total: ${Reglas.soles(datos.totalCentimos)}.');
        _pedidoCreado.add(datos.id);
        await _cargar(mantenerFormulario: true); // El stock mostrado se actualiza.
      case Fallo<Pedido>(:final error):
        await _manejarError(error);
    }
  }

  Future<void> _manejarError(AppError error) async {
    if (error is ErrorHttp && error.campos.isNotEmpty) {
      _estado = _estado.copyWith(
        formulario: _estado.formulario.copyWith(
          errores: Reglas.camposServidorAFormulario(error.campos),
        ),
      );
    }
    notifyListeners();
    emitirAviso(error.mensajeUsuario, esError: true);
    // Stock agotado o producto retirado: se vuelve a consultar para mostrar el dato real.
    if (error is ErrorHttp && (error.status == 409 || error.status == 404)) {
      await _cargar(mantenerFormulario: true);
    }
  }

  @override
  void dispose() {
    _suscripcionFavoritos.cancel();
    _pedidoCreado.close();
    super.dispose();
  }
}
