import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/filtro_catalogo.dart';
import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/pagina_productos.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';

/// Fuente de datos remota expresada con tipos del dominio. Los repositorios dependen de esta
/// interfaz y no de Retrofit, lo que permite probarlos con un mock.
abstract class FuenteRemota {
  Future<Resultado<List<Local>>> locales();

  Future<Resultado<PaginaProductos>> catalogo(FiltroCatalogo filtro, int pagina, int tamano);

  Future<Resultado<Producto>> producto(int id);

  Future<Resultado<List<Producto>>> productosDeLocal(int localId);

  Future<Resultado<Producto>> crearProducto(int localId, ProductoEntrada entrada);

  Future<Resultado<Producto>> actualizarProducto(int localId, int id, ProductoEntrada entrada);

  Future<Resultado<void>> eliminarProducto(int localId, int id);

  Future<Resultado<List<Pedido>>> pedidos();

  Future<Resultado<Pedido>> crearPedido(int productoId, PedidoEntrada entrada);

  Future<Resultado<Pedido>> actualizarPedido(int id, PedidoEntrada entrada);

  Future<Resultado<void>> cancelarPedido(int id);

  Future<Resultado<List<Local>>> favoritos();

  Future<Resultado<void>> agregarFavorito(int localId);

  Future<Resultado<void>> quitarFavorito(int localId);
}
