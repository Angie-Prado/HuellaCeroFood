/// Cuerpo de POST /pedidos (con [productoId]) y de PUT /pedidos/{id} (sin él).
class PedidoEntradaDto {
  const PedidoEntradaDto({
    this.productoId,
    required this.cantidad,
    required this.tipoEntrega,
    this.direccionEntrega,
    required this.comentario,
  });

  final int? productoId;
  final int cantidad;
  final String tipoEntrega;
  final String? direccionEntrega;
  final String comentario;

  /// Los campos nulos se omiten: el servidor los trata como ausentes.
  Map<String, dynamic> toJson() => {
        if (productoId != null) 'productoId': productoId,
        'cantidad': cantidad,
        'tipoEntrega': tipoEntrega,
        if (direccionEntrega != null) 'direccionEntrega': direccionEntrega,
        'comentario': comentario,
      };
}
