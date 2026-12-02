import 'package:equatable/equatable.dart';

/// Producto excedente publicado. Los importes están en céntimos de sol.
class Producto extends Equatable {
  const Producto({
    required this.id,
    required this.localId,
    required this.localNombre,
    required this.nombre,
    required this.descripcion,
    required this.categoria,
    required this.dieta,
    required this.precioOriginalCentimos,
    required this.precioFinalCentimos,
    required this.descuentoPorcentaje,
    required this.stock,
    required this.pesoGramos,
    required this.actualizadoEn,
  });

  final int id;
  final int localId;
  final String localNombre;
  final String nombre;
  final String descripcion;
  final String categoria;
  final String dieta;
  final int precioOriginalCentimos;
  final int precioFinalCentimos;
  final int descuentoPorcentaje;
  final int stock;
  final int pesoGramos;
  final String actualizadoEn;

  bool get disponible => stock > 0;

  @override
  List<Object?> get props => [
        id,
        localId,
        localNombre,
        nombre,
        descripcion,
        categoria,
        dieta,
        precioOriginalCentimos,
        precioFinalCentimos,
        descuentoPorcentaje,
        stock,
        pesoGramos,
        actualizadoEn,
      ];
}
