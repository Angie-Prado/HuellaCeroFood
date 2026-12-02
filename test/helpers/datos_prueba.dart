import 'package:huella_t3/domain/catalogo/local.dart';
import 'package:huella_t3/domain/catalogo/pagina_productos.dart';
import 'package:huella_t3/domain/catalogo/producto.dart';
import 'package:huella_t3/domain/origen.dart';
import 'package:huella_t3/domain/pedidos/estado_pedido.dart';
import 'package:huella_t3/domain/pedidos/pedido.dart';
import 'package:huella_t3/domain/pedidos/tipo_entrega.dart';

Producto productoPrueba({int id = 1, int localId = 10, int stock = 5, String nombre = 'Pan del día'}) =>
    Producto(
      id: id,
      localId: localId,
      localNombre: 'Panadería Sol',
      nombre: nombre,
      descripcion: 'Pan fresco',
      categoria: 'Panadería',
      dieta: 'Vegetariano',
      precioOriginalCentimos: 2000,
      precioFinalCentimos: 1000,
      descuentoPorcentaje: 50,
      stock: stock,
      pesoGramos: 300,
      actualizadoEn: '2026-01-01T10:00:00Z',
    );

PaginaProductos paginaPrueba({
  List<Producto>? items,
  int pagina = 1,
  int totalPaginas = 1,
  Origen origen = Origen.red,
}) {
  final lista = items ?? [productoPrueba()];
  return PaginaProductos(
    items: lista,
    pagina: pagina,
    totalPaginas: totalPaginas,
    total: lista.length,
    origen: origen,
  );
}

Local localPrueba({int id = 10}) => Local(
      id: id,
      nombre: 'Panadería Sol',
      direccion: 'Av. España 123',
      horario: '8:00 - 20:00',
      categoria: 'Panadería',
      productosActivos: 3,
      latitud: -8.11,
      longitud: -79.02,
    );

Pedido pedidoPrueba({int id = 100, EstadoPedido estado = EstadoPedido.reservado, int cantidad = 2}) => Pedido(
      id: id,
      productoId: 1,
      productoNombre: 'Pan del día',
      localId: 10,
      localNombre: 'Panadería Sol',
      cantidad: cantidad,
      precioUnitarioCentimos: 1000,
      totalCentimos: 1000 * cantidad,
      tipoEntrega: TipoEntrega.recojo,
      direccionEntrega: null,
      comentario: '',
      estado: estado,
      creadoEn: '2026-01-01T10:00:00Z',
    );
