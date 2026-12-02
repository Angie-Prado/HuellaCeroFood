import 'json_utils.dart';

class ProductoDto {
  const ProductoDto({
    this.id,
    this.localId,
    this.localNombre,
    this.nombre,
    this.descripcion,
    this.categoria,
    this.dieta,
    this.precioOriginalCentimos,
    this.precioFinalCentimos,
    this.descuentoPorcentaje,
    this.stock,
    this.pesoGramos,
    this.actualizadoEn,
  });

  factory ProductoDto.fromJson(Map<String, dynamic> json) => ProductoDto(
        id: jsonInt(json['id']),
        localId: jsonInt(json['localId']),
        localNombre: jsonString(json['localNombre']),
        nombre: jsonString(json['nombre']),
        descripcion: jsonString(json['descripcion']),
        categoria: jsonString(json['categoria']),
        dieta: jsonString(json['dieta']),
        precioOriginalCentimos: jsonInt(json['precioOriginalCentimos']),
        precioFinalCentimos: jsonInt(json['precioFinalCentimos']),
        descuentoPorcentaje: jsonInt(json['descuentoPorcentaje']),
        stock: jsonInt(json['stock']),
        pesoGramos: jsonInt(json['pesoGramos']),
        actualizadoEn: jsonString(json['actualizadoEn']),
      );

  final int? id;
  final int? localId;
  final String? localNombre;
  final String? nombre;
  final String? descripcion;
  final String? categoria;
  final String? dieta;
  final int? precioOriginalCentimos;
  final int? precioFinalCentimos;
  final int? descuentoPorcentaje;
  final int? stock;
  final int? pesoGramos;
  final String? actualizadoEn;
}
