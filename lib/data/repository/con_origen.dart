import 'package:equatable/equatable.dart';

import '../../domain/origen.dart';

/// Dato acompañado de su origen, para avisar al usuario cuando ve datos guardados.
class ConOrigen<T> extends Equatable {
  const ConOrigen(this.datos, this.origen);

  final T datos;
  final Origen origen;

  bool get desdeCache => origen == Origen.cache;

  @override
  List<Object?> get props => [datos, origen];
}
