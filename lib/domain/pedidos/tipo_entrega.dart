enum TipoEntrega {
  recojo('RECOJO', 'Recojo en tienda'),
  delivery('DELIVERY', 'Delivery');

  const TipoEntrega(this.codigo, this.etiqueta);

  /// Valor que usa el servidor REST.
  final String codigo;
  final String etiqueta;

  static TipoEntrega desde(String? valor) => TipoEntrega.values.firstWhere(
        (e) => e.codigo == valor,
        orElse: () => TipoEntrega.recojo,
      );
}
