class ProductoEntradaDto {
  const ProductoEntradaDto({
    required this.nombre,
    required this.descripcion,
    required this.categoria,
    required this.dieta,
    required this.precioOriginalCentimos,
    required this.precioFinalCentimos,
    required this.stock,
    required this.pesoGramos,
  });

  final String nombre;
  final String descripcion;
  final String categoria;
  final String dieta;
  final int precioOriginalCentimos;
  final int precioFinalCentimos;
  final int stock;
  final int pesoGramos;

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'descripcion': descripcion,
        'categoria': categoria,
        'dieta': dieta,
        'precioOriginalCentimos': precioOriginalCentimos,
        'precioFinalCentimos': precioFinalCentimos,
        'stock': stock,
        'pesoGramos': pesoGramos,
      };
}
