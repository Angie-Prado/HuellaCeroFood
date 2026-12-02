import 'json_utils.dart';

class PedidoDto {
  const PedidoDto({
    this.id,
    this.productoId,
    this.productoNombre,
    this.localId,
    this.localNombre,
    this.cantidad,
    this.precioUnitarioCentimos,
    this.totalCentimos,
    this.tipoEntrega,
    this.direccionEntrega,
    this.comentario,
    this.estado,
    this.creadoEn,
  });

  factory PedidoDto.fromJson(Map<String, dynamic> json) => PedidoDto(
        id: jsonInt(json['id']),
        productoId: jsonInt(json['productoId']),
        productoNombre: jsonString(json['productoNombre']),
        localId: jsonInt(json['localId']),
        localNombre: jsonString(json['localNombre']),
        cantidad: jsonInt(json['cantidad']),
        precioUnitarioCentimos: jsonInt(json['precioUnitarioCentimos']),
        totalCentimos: jsonInt(json['totalCentimos']),
        tipoEntrega: jsonString(json['tipoEntrega']),
        direccionEntrega: jsonString(json['direccionEntrega']),
        comentario: jsonString(json['comentario']),
        estado: jsonString(json['estado']),
        creadoEn: jsonString(json['creadoEn']),
      );

  final int? id;
  final int? productoId;
  final String? productoNombre;
  final int? localId;
  final String? localNombre;
  final int? cantidad;
  final int? precioUnitarioCentimos;
  final int? totalCentimos;
  final String? tipoEntrega;
  final String? direccionEntrega;
  final String? comentario;
  final String? estado;
  final String? creadoEn;
}
