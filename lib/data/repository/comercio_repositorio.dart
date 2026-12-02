import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import 'con_origen.dart';

abstract class ComercioRepositorio {
  Future<Resultado<ConOrigen<List<Producto>>>> productos(int localId);

  Future<Resultado<Producto>> crear(int localId, ProductoEntrada entrada);

  Future<Resultado<Producto>> actualizar(int localId, int id, ProductoEntrada entrada);

  Future<Resultado<void>> eliminar(int localId, int id);
}
