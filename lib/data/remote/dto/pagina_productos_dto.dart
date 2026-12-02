import 'json_utils.dart';
import 'producto_dto.dart';

class PaginaProductosDto {
  const PaginaProductosDto({
    this.items,
    this.pagina,
    this.tamano,
    this.total,
    this.totalPaginas,
  });

  factory PaginaProductosDto.fromJson(Map<String, dynamic> json) {
    final crudos = json['items'];
    return PaginaProductosDto(
      items: crudos is List
          ? crudos.map((e) => ProductoDto.fromJson(e as Map<String, dynamic>)).toList()
          : null,
      pagina: jsonInt(json['pagina']),
      tamano: jsonInt(json['tamano']),
      total: jsonInt(json['total']),
      totalPaginas: jsonInt(json['totalPaginas']),
    );
  }

  final List<ProductoDto>? items;
  final int? pagina;
  final int? tamano;
  final int? total;
  final int? totalPaginas;
}
