import '../../domain/catalogo/filtro_catalogo.dart';
import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';

/// Contrato de la copia local del catálogo (la app sigue mostrando datos sin conexión).
/// La implementación real usa sqflite; las pruebas usan mocks.
abstract class CacheCatalogo {
  Future<void> guardarProductos(List<Producto> items);

  /// Sincroniza la copia con la lista completa del servidor para ese filtro: guarda los recibidos y
  /// deja sin stock los guardados que ya no aparecen (agotados o retirados), así no se ofrecen sin conexión.
  Future<void> reemplazarProductos(FiltroCatalogo filtro, List<Producto> items);

  Future<List<Producto>> productos(FiltroCatalogo filtro);

  Future<Producto?> producto(int id);

  Future<void> eliminarProducto(int id);

  Future<List<Producto>> productosDeLocal(int localId);

  Future<void> reemplazarProductosDeLocal(int localId, List<Producto> items);

  Future<void> guardarLocales(List<Local> items);

  Future<List<Local>> locales();

  // --- MÉTODOS NUEVOS PARA MODO OFFLINE (COMERCIO) ---
  Future<Producto?> guardarProductoPendiente(int localId, ProductoEntrada entrada);

  Future<Producto?> actualizarProductoPendiente(int localId, int id, ProductoEntrada entrada);

  Future<List<Producto>> productosPendientes();

  Future<void> confirmarProducto(int idTemporal, Producto sincronizado);
}