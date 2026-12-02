import '../../core/conectividad/con_reintento.dart';
import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import '../../domain/origen.dart';
import '../local/cache_catalogo.dart';
import '../remote/fuente_remota.dart';
import 'comercio_repositorio.dart';
import 'con_origen.dart';
import 'es_no_encontrado.dart';

class ComercioRepositorioImpl implements ComercioRepositorio {
  ComercioRepositorioImpl(this._remota, this._cache, {Espera esperar = esperaReal})
      : _esperar = esperar;

  final FuenteRemota _remota;
  final CacheCatalogo _cache;
  final Espera _esperar;

  @override
  Future<Resultado<ConOrigen<List<Producto>>>> productos(int localId) async {
    final r = await conReintento(() => _remota.productosDeLocal(localId), esperar: _esperar);
    switch (r) {
      case Exito<List<Producto>>(:final datos):
        await _cache.reemplazarProductosDeLocal(localId, datos);
        return Exito<ConOrigen<List<Producto>>>(ConOrigen(datos, Origen.red));
      case Fallo<List<Producto>>(:final error):
        if (!error.esDeRed) return Fallo<ConOrigen<List<Producto>>>(error);
        // Sin conexión se muestra la última copia, aunque esté vacía.
        return Exito<ConOrigen<List<Producto>>>(
          ConOrigen(await _cache.productosDeLocal(localId), Origen.cache),
        );
    }
  }

  @override
  Future<Resultado<Producto>> crear(int localId, ProductoEntrada entrada) async {
    final r = await _remota.crearProducto(localId, entrada);
    if (r is Exito<Producto>) {
      await _cache.guardarProductos([r.datos]);
      return r;
    }

    // FALLBACK OFFLINE: Si el servidor cayó o no hay red, guarda localmente con pendiente = 1
    if (r is Fallo<Producto> && r.error.esDeRed) {
      final productoOffline = await _cache.guardarProductoPendiente(localId, entrada);
      if (productoOffline != null) return Exito<Producto>(productoOffline);
    }
    return r;
  }

  @override
  Future<Resultado<Producto>> actualizar(int localId, int id, ProductoEntrada entrada) async {
    final r = await _remota.actualizarProducto(localId, id, entrada);
    if (r is Exito<Producto>) {
      await _cache.guardarProductos([r.datos]);
      return r;
    }

    // FALLBACK OFFLINE: Actualiza en SQLite y marca pendiente = 1
    if (r is Fallo<Producto> && r.error.esDeRed) {
      final actualizadoOffline = await _cache.actualizarProductoPendiente(localId, id, entrada);
      if (actualizadoOffline != null) return Exito<Producto>(actualizadoOffline);
    }
    return r;
  }

  @override
  Future<Resultado<void>> eliminar(int localId, int id) async {
    final r = await _remota.eliminarProducto(localId, id);
    final eliminado = r is Exito<void> || (r is Fallo<void> && r.error.esNoEncontrado);
    if (eliminado) await _cache.eliminarProducto(id);
    return r;
  }
}