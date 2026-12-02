import 'package:equatable/equatable.dart';

/// Datos que el comercio envía para crear o actualizar un producto.
class ProductoEntrada extends Equatable {
  const ProductoEntrada({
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

  @override
  List<Object?> get props => [
        nombre,
        descripcion,
        categoria,
        dieta,
        precioOriginalCentimos,
        precioFinalCentimos,
        stock,
        pesoGramos,
      ];
}
