import 'package:equatable/equatable.dart';

/// Comercio aliado que publica excedentes.
class Local extends Equatable {
  const Local({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.horario,
    required this.categoria,
    this.productosActivos = 0,
    this.latitud,
    this.longitud,
  });

  final int id;
  final String nombre;
  final String direccion;
  final String horario;
  final String categoria;
  final int productosActivos;

  /// Ubicación del comercio para el mapa; nula si el servidor no la envía.
  final double? latitud;
  final double? longitud;

  bool get tieneUbicacion => latitud != null && longitud != null;

  @override
  List<Object?> get props =>
      [id, nombre, direccion, horario, categoria, productosActivos, latitud, longitud];
}
