import 'package:equatable/equatable.dart';

import 'tipo_entrega.dart';

/// Datos de un pedido: cantidad, modalidad y datos de entrega.
class PedidoEntrada extends Equatable {
  const PedidoEntrada({
    required this.cantidad,
    required this.tipoEntrega,
    required this.direccionEntrega,
    required this.comentario,
  });

  final int cantidad;
  final TipoEntrega tipoEntrega;
  final String? direccionEntrega;
  final String comentario;

  @override
  List<Object?> get props => [cantidad, tipoEntrega, direccionEntrega, comentario];
}
