import 'dart:async';

import '../../../core/reglas/reglas.dart';
import '../../../core/resultado/app_error.dart';
import '../../../core/resultado/resultado.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/con_origen.dart';
import '../../../data/repository/pedidos_repositorio.dart';
import '../../../domain/catalogo/producto.dart';
import '../../../domain/pedidos/pedido.dart';
import '../../../domain/pedidos/pedido_entrada.dart';
import '../../../domain/pedidos/tipo_entrega.dart';
import '../../state/ui_state.dart';
import '../base_view_model.dart';
import 'formulario_pedido.dart';
import 'pedidos_ui_state.dart';

/// Pedidos del usuario: lista (copia local + servidor), edición y cancelación.
class PedidosViewModel extends BaseViewModel {
  PedidosViewModel(this._repositorio, this._catalogo) {
    _suscripcion = _repositorio.pedidos.listen((lista) {
      _estado = _estado.copyWith(
        lista: lista.isEmpty ? const UiVacio<List<Pedido>>() : UiExito<List<Pedido>>(lista),
      );
      notifyListeners();
    });
    refrescar();
  }

  final PedidosRepositorio _repositorio;
  final CatalogoRepositorio _catalogo;
  late final StreamSubscription<List<Pedido>> _suscripcion;

  PedidosUiState _estado = const PedidosUiState();

  PedidosUiState get estado => _estado;

  Future<void> refrescar() async {
    _estado = _estado.copyWith(refrescando: true);
    notifyListeners();
    final r = await _repositorio.refrescar();
    if (liberado) return;
    _estado = _estado.copyWith(refrescando: false);
    if (r is Fallo<void>) {
      // Si hay copia local ya se ve; si no, se muestra el error.
      if (_estado.lista is UiCargando<List<Pedido>>) {
        _estado = _estado.copyWith(lista: UiError<List<Pedido>>(r.error));
      } else {
        emitirAviso(r.error.mensajeUsuario, esError: true);
      }
    }
    notifyListeners();
  }

  /// Abre el diálogo de edición. Consulta el stock actual para validar la cantidad.
  Future<void> abrirEdicion(Pedido pedido) async {
    if (!pedido.editable) return;
    final r = await _catalogo.producto(pedido.productoId);
    if (liberado) return;
    var stock = pedido.cantidad; // Sin datos del producto, solo se puede conservar lo reservado.
    if (r is Exito<ConOrigen<Producto>>) stock = r.datos.datos.stock + pedido.cantidad;
    _estado = _estado.copyWith(edicion: EdicionPedido.desde(pedido, stock));
    notifyListeners();
  }

  void cerrarEdicion() {
    _estado = _estado.copyWith(edicion: null);
    notifyListeners();
  }

  void cambiarCantidad(int c) => _editar((f) => f.copyWith(cantidad: c).sinError('cantidad'));

  void cambiarTipoEntrega(TipoEntrega t) =>
      _editar((f) => f.copyWith(tipoEntrega: t).sinError('direccion'));

  void cambiarDireccion(String t) => _editar((f) => f.copyWith(direccion: t).sinError('direccion'));

  void cambiarComentario(String t) => _editar((f) => f.copyWith(comentario: t).sinError('comentario'));

  void _editar(FormularioPedido Function(FormularioPedido) cambio) {
    final e = _estado.edicion;
    if (e == null) return;
    _estado = _estado.copyWith(edicion: e.copyWith(formulario: cambio(e.formulario)));
    notifyListeners();
  }

  /// Guarda los cambios. Devuelve `true` si se guardó (la pantalla cierra el diálogo).
  Future<bool> guardarEdicion() async {
    final e = _estado.edicion;
    if (e == null || e.guardando) return false;
    final f = e.formulario;

    final v = Reglas.validarPedido(
      cantidad: f.cantidad,
      tipoEntrega: f.tipoEntrega,
      direccion: f.direccion,
      comentario: f.comentario,
      stockDisponible: e.stockDisponible,
    );
    if (!v.esValido) {
      _estado = _estado.copyWith(edicion: e.copyWith(formulario: f.copyWith(errores: v.errores)));
      notifyListeners();
      return false;
    }

    _estado = _estado.copyWith(edicion: e.copyWith(guardando: true));
    notifyListeners();
    final PedidoEntrada entrada = v.valor!;
    final r = await _repositorio.actualizar(e.pedido.id, entrada);
    if (liberado) return false;

    switch (r) {
      case Exito<Pedido>():
        _estado = _estado.copyWith(edicion: null);
        notifyListeners();
        emitirAviso('Pedido actualizado.');
        return true;
      case Fallo<Pedido>(:final error):
        final actual = _estado.edicion ?? e;
        var form = actual.formulario;
        if (error is ErrorHttp && error.campos.isNotEmpty) {
          form = form.copyWith(errores: Reglas.camposServidorAFormulario(error.campos));
        }
        _estado = _estado.copyWith(edicion: actual.copyWith(formulario: form, guardando: false));
        notifyListeners();
        emitirAviso(error.mensajeUsuario, esError: true);
        return false;
    }
  }

  Future<void> cancelar(Pedido pedido) async {
    if (_estado.cancelandoId != null) return;
    _estado = _estado.copyWith(cancelandoId: pedido.id);
    notifyListeners();
    final r = await _repositorio.cancelar(pedido.id);
    if (liberado) return;
    _estado = _estado.copyWith(cancelandoId: null);
    notifyListeners();
    switch (r) {
      case Exito<void>():
        emitirAviso('Pedido cancelado. Las unidades volvieron al stock.');
      case Fallo<void>(:final error):
        emitirAviso(error.mensajeUsuario, esError: true);
    }
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}
