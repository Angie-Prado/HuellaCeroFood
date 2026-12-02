import '../../core/resultado/resultado.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';

abstract class PedidosRepositorio {
  /// Pedidos guardados en la copia local; el servidor la actualiza con [refrescar].
  Stream<List<Pedido>> get pedidos;

  Future<Resultado<void>> refrescar();

  Future<Resultado<Pedido>> crear(int productoId, PedidoEntrada entrada);

  Future<Resultado<Pedido>> actualizar(int id, PedidoEntrada entrada);

  Future<Resultado<void>> cancelar(int id);
}
