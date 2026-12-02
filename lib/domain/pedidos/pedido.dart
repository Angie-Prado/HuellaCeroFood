import 'package:equatable/equatable.dart';

import 'estado_pedido.dart';
import 'tipo_entrega.dart';

class Pedido extends Equatable {
  const Pedido({
    required this.id,
    required this.productoId,
    required this.productoNombre,
    required this.localId,
    required this.localNombre,
    required this.cantidad,
    required this.precioUnitarioCentimos,
    required this.totalCentimos,
    required this.tipoEntrega,
    required this.direccionEntrega,
    required this.comentario,
    required this.estado,
    required this.creadoEn,
  });

  final int id;
  final int productoId;
  final String productoNombre;
  final int localId;
  final String localNombre;
  final int cantidad;
  final int precioUnitarioCentimos;
  final int totalCentimos;
  final TipoEntrega tipoEntrega;
  final String? direccionEntrega;
  final String comentario;
  final EstadoPedido estado;
  final String creadoEn;

  bool get editable => estado == EstadoPedido.reservado;

  @override
  List<Object?> get props => [
        id,
        productoId,
        productoNombre,
        localId,
        localNombre,
        cantidad,
        precioUnitarioCentimos,
        totalCentimos,
        tipoEntrega,
        direccionEntrega,
        comentario,
        estado,
        creadoEn,
      ];
}
