import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/filtro_catalogo.dart';
import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/pagina_productos.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';
import 'dto/local_dto.dart';
import 'dto/pedido_dto.dart';
import 'dto/producto_dto.dart';
import 'fuente_remota.dart';
import 'huella_api.dart';
import 'llamada_segura.dart';
import 'mapeadores_dto.dart';

/// Implementación de [FuenteRemota] con Retrofit: convierte DTOs en modelos del dominio
/// y cualquier fallo en un [Fallo] con [AppError].
class FuenteRemotaRetrofit implements FuenteRemota {
  FuenteRemotaRetrofit(this._api);

  final HuellaApi _api;

  List<Local> _locales(List<LocalDto> d) => d.map((e) => e.aDominio()).toList();

  List<Producto> _productos(List<ProductoDto> d) => d.map((e) => e.aDominio()).toList();

  List<Pedido> _pedidos(List<PedidoDto> d) => d.map((e) => e.aDominio()).toList();

  @override
  Future<Resultado<List<Local>>> locales() => llamar(_api.locales, _locales);

  @override
  Future<Resultado<PaginaProductos>> catalogo(FiltroCatalogo filtro, int pagina, int tamano) =>
      llamar(
        () => _api.productos(
          categoria: filtro.categoria,
          dieta: filtro.dieta,
          localId: filtro.localId,
          pagina: pagina,
          tamano: tamano,
        ),
        (d) => d.aDominio(),
      );

  @override
  Future<Resultado<Producto>> producto(int id) =>
      llamar(() => _api.producto(id), (d) => d.aDominio());

  @override
  Future<Resultado<List<Producto>>> productosDeLocal(int localId) =>
      llamar(() => _api.productosDeLocal(localId), _productos);

  @override
  Future<Resultado<Producto>> crearProducto(int localId, ProductoEntrada entrada) =>
      llamar(() => _api.crearProducto(localId, entrada.aDto()), (d) => d.aDominio());

  @override
  Future<Resultado<Producto>> actualizarProducto(int localId, int id, ProductoEntrada entrada) =>
      llamar(() => _api.actualizarProducto(localId, id, entrada.aDto()), (d) => d.aDominio());

  @override
  Future<Resultado<void>> eliminarProducto(int localId, int id) =>
      llamarSinCuerpo(() => _api.eliminarProducto(localId, id));

  @override
  Future<Resultado<List<Pedido>>> pedidos() => llamar(_api.pedidos, _pedidos);

  @override
  Future<Resultado<Pedido>> crearPedido(int productoId, PedidoEntrada entrada) => llamar(
        () => _api.crearPedido(entrada.aDto(productoId: productoId)),
        (d) => d.aDominio(),
      );

  @override
  Future<Resultado<Pedido>> actualizarPedido(int id, PedidoEntrada entrada) =>
      llamar(() => _api.actualizarPedido(id, entrada.aDto()), (d) => d.aDominio());

  @override
  Future<Resultado<void>> cancelarPedido(int id) => llamarSinCuerpo(() => _api.cancelarPedido(id));

  @override
  Future<Resultado<List<Local>>> favoritos() => llamar(_api.favoritos, _locales);

  @override
  Future<Resultado<void>> agregarFavorito(int localId) =>
      llamarSinCuerpo(() => _api.agregarFavorito(localId));

  @override
  Future<Resultado<void>> quitarFavorito(int localId) =>
      llamarSinCuerpo(() => _api.quitarFavorito(localId));
}
