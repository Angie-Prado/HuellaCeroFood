import '../../core/config/app_config.dart';
import '../../core/conectividad/con_reintento.dart';
import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/filtro_catalogo.dart';
import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/pagina_productos.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/origen.dart';
import '../local/cache_catalogo.dart';
import '../remote/fuente_remota.dart';
import 'catalogo_repositorio.dart';
import 'con_origen.dart';
import 'es_no_encontrado.dart';

class CatalogoRepositorioImpl implements CatalogoRepositorio {
  CatalogoRepositorioImpl(this._remota, this._cache, {Espera esperar = esperaReal})
      : _esperar = esperar;

  final FuenteRemota _remota;
  final CacheCatalogo _cache;
  final Espera _esperar;

  @override
  Future<Resultado<PaginaProductos>> catalogo(FiltroCatalogo filtro, int pagina) async {
    final r = await conReintento(
      () => _remota.catalogo(filtro, pagina, AppConfig.tamanoPagina),
      esperar: _esperar,
    );
    switch (r) {
      case Exito<PaginaProductos>(:final datos):
        // Si toda la colección cabe en la página 1, la copia local queda idéntica al servidor.
        if (pagina == 1 && datos.totalPaginas <= 1) {
          await _cache.reemplazarProductos(filtro, datos.items);
        } else {
          await _cache.guardarProductos(datos.items);
        }
        return r;
      case Fallo<PaginaProductos>(:final error):
        if (!error.esDeRed || pagina != 1) return r;
        final guardados = (await _cache.productos(filtro)).where((p) => p.disponible).toList();
        if (guardados.isEmpty) return r;
        return Exito<PaginaProductos>(
          PaginaProductos(
            items: guardados,
            pagina: 1,
            totalPaginas: 1,
            total: guardados.length,
            origen: Origen.cache,
          ),
        );
    }
  }

  @override
  Future<Resultado<ConOrigen<Producto>>> producto(int id) async {
    final r = await conReintento(() => _remota.producto(id), esperar: _esperar);
    switch (r) {
      case Exito<Producto>(:final datos):
        await _cache.guardarProductos([datos]);
        return Exito<ConOrigen<Producto>>(ConOrigen(datos, Origen.red));
      case Fallo<Producto>(:final error):
        if (error.esNoEncontrado) await _cache.eliminarProducto(id);
        final guardado = error.esDeRed ? await _cache.producto(id) : null;
        if (guardado != null) {
          return Exito<ConOrigen<Producto>>(ConOrigen(guardado, Origen.cache));
        }
        return Fallo<ConOrigen<Producto>>(error);
    }
  }

  @override
  Future<Resultado<ConOrigen<List<Local>>>> locales() async {
    final r = await conReintento(_remota.locales, esperar: _esperar);
    switch (r) {
      case Exito<List<Local>>(:final datos):
        await _cache.guardarLocales(datos);
        return Exito<ConOrigen<List<Local>>>(ConOrigen(datos, Origen.red));
      case Fallo<List<Local>>(:final error):
        final guardados = error.esDeRed ? await _cache.locales() : <Local>[];
        if (guardados.isEmpty) return Fallo<ConOrigen<List<Local>>>(error);
        return Exito<ConOrigen<List<Local>>>(ConOrigen(guardados, Origen.cache));
    }
  }
}
