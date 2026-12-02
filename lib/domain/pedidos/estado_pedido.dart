enum EstadoPedido {
  reservado('RESERVADO', 'Reservado'),
  completado('COMPLETADO', 'Completado'),
  cancelado('CANCELADO', 'Cancelado');

  const EstadoPedido(this.codigo, this.etiqueta);

  /// Valor que usa el servidor REST.
  final String codigo;
  final String etiqueta;

  static EstadoPedido desde(String? valor) => EstadoPedido.values.firstWhere(
        (e) => e.codigo == valor,
        orElse: () => EstadoPedido.reservado,
      );
}
