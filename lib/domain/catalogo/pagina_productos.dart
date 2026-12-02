import 'package:equatable/equatable.dart';

import '../origen.dart';
import 'producto.dart';

class PaginaProductos extends Equatable {
  const PaginaProductos({
    required this.items,
    required this.pagina,
    required this.totalPaginas,
    required this.total,
    this.origen = Origen.red,
  });

  final List<Producto> items;
  final int pagina;
  final int totalPaginas;
  final int total;
  final Origen origen;

  bool get hayMas => origen == Origen.red && pagina < totalPaginas;

  @override
  List<Object?> get props => [items, pagina, totalPaginas, total, origen];
}
