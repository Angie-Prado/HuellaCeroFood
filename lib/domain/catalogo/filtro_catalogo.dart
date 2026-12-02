import 'package:equatable/equatable.dart';

import 'producto.dart';

/// Filtros del catálogo. [localId] limita el catálogo a un comercio (pantalla de un local).
class FiltroCatalogo extends Equatable {
  const FiltroCatalogo({this.categoria, this.dieta, this.localId});

  final String? categoria;
  final String? dieta;
  final int? localId;

  FiltroCatalogo conCategoria(String? valor) =>
      FiltroCatalogo(categoria: valor, dieta: dieta, localId: localId);

  FiltroCatalogo conDieta(String? valor) =>
      FiltroCatalogo(categoria: categoria, dieta: valor, localId: localId);

  bool cumple(Producto p) =>
      (categoria == null || p.categoria == categoria) &&
      (dieta == null || p.dieta == dieta) &&
      (localId == null || p.localId == localId);

  @override
  List<Object?> get props => [categoria, dieta, localId];
}
