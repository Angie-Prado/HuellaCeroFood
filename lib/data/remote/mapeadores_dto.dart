import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/pagina_productos.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import '../../domain/pedidos/estado_pedido.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';
import '../../domain/pedidos/tipo_entrega.dart';
import 'dto/json_utils.dart';
import 'dto/local_dto.dart';
import 'dto/pagina_productos_dto.dart';
import 'dto/pedido_dto.dart';
import 'dto/pedido_entrada_dto.dart';
import 'dto/producto_dto.dart';
import 'dto/producto_entrada_dto.dart';

T _requerido<T>(T? valor, String campo) {
  if (valor == null) throw RespuestaIncompletaException(campo);
  return valor;
}

extension LocalDtoADominio on LocalDto {
  Local aDominio() => Local(
        id: _requerido(id, 'id'),
        nombre: nombre ?? '',
        direccion: direccion ?? '',
        horario: horario ?? '',
        categoria: categoria ?? '',
        productosActivos: productosActivos ?? 0,
        latitud: latitud,
        longitud: longitud,
      );
}

extension ProductoDtoADominio on ProductoDto {
  Producto aDominio() => Producto(
        id: _requerido(id, 'id'),
        localId: _requerido(localId, 'localId'),
        localNombre: localNombre ?? '',
        nombre: nombre ?? '',
        descripcion: descripcion ?? '',
        categoria: categoria ?? '',
        dieta: dieta ?? '',
        precioOriginalCentimos: _requerido(precioOriginalCentimos, 'precioOriginalCentimos'),
        precioFinalCentimos: _requerido(precioFinalCentimos, 'precioFinalCentimos'),
        descuentoPorcentaje: descuentoPorcentaje ?? 0,
        stock: stock ?? 0,
        pesoGramos: pesoGramos ?? 0,
        actualizadoEn: actualizadoEn ?? '',
      );
}

extension PaginaProductosDtoADominio on PaginaProductosDto {
  PaginaProductos aDominio() => PaginaProductos(
        items: (items ?? const <ProductoDto>[]).map((e) => e.aDominio()).toList(),
        pagina: pagina ?? 1,
        totalPaginas: totalPaginas ?? 1,
        total: total ?? 0,
      );
}

extension PedidoDtoADominio on PedidoDto {
  Pedido aDominio() {
    final cantidadFinal = cantidad ?? 1;
    final unitario = precioUnitarioCentimos ?? 0;
    return Pedido(
      id: _requerido(id, 'id'),
      productoId: _requerido(productoId, 'productoId'),
      productoNombre: productoNombre ?? '',
      localId: localId ?? 0,
      localNombre: localNombre ?? '',
      cantidad: cantidadFinal,
      precioUnitarioCentimos: unitario,
      totalCentimos: totalCentimos ?? (cantidadFinal * unitario),
      tipoEntrega: TipoEntrega.desde(tipoEntrega),
      direccionEntrega: direccionEntrega,
      comentario: comentario ?? '',
      estado: EstadoPedido.desde(estado),
      creadoEn: creadoEn ?? '',
    );
  }
}

extension ProductoEntradaADto on ProductoEntrada {
  ProductoEntradaDto aDto() => ProductoEntradaDto(
        nombre: nombre,
        descripcion: descripcion,
        categoria: categoria,
        dieta: dieta,
        precioOriginalCentimos: precioOriginalCentimos,
        precioFinalCentimos: precioFinalCentimos,
        stock: stock,
        pesoGramos: pesoGramos,
      );
}

extension PedidoEntradaADto on PedidoEntrada {
  PedidoEntradaDto aDto({int? productoId}) => PedidoEntradaDto(
        productoId: productoId,
        cantidad: cantidad,
        tipoEntrega: tipoEntrega.codigo,
        direccionEntrega: direccionEntrega,
        comentario: comentario,
      );
}
