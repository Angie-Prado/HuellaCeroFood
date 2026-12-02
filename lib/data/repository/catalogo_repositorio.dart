import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/filtro_catalogo.dart';
import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/pagina_productos.dart';
import '../../domain/catalogo/producto.dart';
import 'con_origen.dart';

// Repositorios offline-first: el servidor es la fuente principal y sqflite guarda una copia.
// - Lecturas: se piden al servidor (con reintento ante fallos de red); si no hay conexión,
//   se devuelve la copia local marcada como Origen.cache.
// - Escrituras que afectan stock (pedidos, publicaciones) exigen conexión: el stock debe
//   confirmarlo el servidor. Los favoritos sí se encolan sin conexión.

abstract class CatalogoRepositorio {
  Future<Resultado<PaginaProductos>> catalogo(FiltroCatalogo filtro, int pagina);

  Future<Resultado<ConOrigen<Producto>>> producto(int id);

  Future<Resultado<ConOrigen<List<Local>>>> locales();
}
