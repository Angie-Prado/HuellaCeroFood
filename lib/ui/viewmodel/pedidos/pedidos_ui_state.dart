import '../../../domain/pedidos/pedido.dart';
import '../../state/aviso.dart';
import '../../state/ui_state.dart';
import 'formulario_pedido.dart';

/// Pedido que se está editando en el diálogo.
class EdicionPedido {
  const EdicionPedido({
    required this.pedido,
    required this.formulario,
    required this.stockDisponible,
    this.guardando = false,
  });

  final Pedido pedido;
  final FormularioPedido formulario;

  /// Unidades que puede tomar: stock actual del producto + lo ya reservado.
  final int stockDisponible;
  final bool guardando;

  EdicionPedido copyWith({FormularioPedido? formulario, bool? guardando}) => EdicionPedido(
        pedido: pedido,
        formulario: formulario ?? this.formulario,
        stockDisponible: stockDisponible,
        guardando: guardando ?? this.guardando,
      );

  static EdicionPedido desde(Pedido p, int stockDisponible) => EdicionPedido(
        pedido: p,
        stockDisponible: stockDisponible,
        formulario: FormularioPedido(
          cantidad: p.cantidad,
          tipoEntrega: p.tipoEntrega,
          direccion: p.direccionEntrega ?? '',
          comentario: p.comentario,
        ),
      );
}

class PedidosUiState {
  const PedidosUiState({
    this.lista = const UiCargando<List<Pedido>>(),
    this.refrescando = false,
    this.edicion,
    this.cancelandoId,
  });

  final UiState<List<Pedido>> lista;
  final bool refrescando;
  final EdicionPedido? edicion;
  final int? cancelandoId;

  PedidosUiState copyWith({
    UiState<List<Pedido>>? lista,
    bool? refrescando,
    Object? edicion = sinCambio,
    Object? cancelandoId = sinCambio,
  }) =>
      PedidosUiState(
        lista: lista ?? this.lista,
        refrescando: refrescando ?? this.refrescando,
        edicion: identical(edicion, sinCambio) ? this.edicion : edicion as EdicionPedido?,
        cancelandoId: identical(cancelandoId, sinCambio) ? this.cancelandoId : cancelandoId as int?,
      );
}

