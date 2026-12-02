import 'json_utils.dart';

class LocalDto {
  const LocalDto({
    this.id,
    this.nombre,
    this.direccion,
    this.horario,
    this.categoria,
    this.productosActivos,
    this.latitud,
    this.longitud,
  });

  factory LocalDto.fromJson(Map<String, dynamic> json) => LocalDto(
        id: jsonInt(json['id']),
        nombre: jsonString(json['nombre']),
        direccion: jsonString(json['direccion']),
        horario: jsonString(json['horario']),
        categoria: jsonString(json['categoria']),
        productosActivos: jsonInt(json['productosActivos']),
        latitud: jsonDouble(json['latitud']),
        longitud: jsonDouble(json['longitud']),
      );

  final int? id;
  final String? nombre;
  final String? direccion;
  final String? horario;
  final String? categoria;
  final int? productosActivos;
  final double? latitud;
  final double? longitud;
}
