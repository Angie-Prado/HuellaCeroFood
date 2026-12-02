import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';

abstract class CachePedidos {
  Stream<List<Pedido>> observar();

  Future<void> reemplazarTodos(List<Pedido> items);

  Future<void> guardar(Pedido pedido, {bool pendiente = false});

  Future<void> marcarCancelado(int id, {bool pendiente = false});

  // --- MÉTODOS NUEVOS PARA MODO OFFLINE (PEDIDOS) ---
  Future<Pedido?> guardarPendiente(int productoId, PedidoEntrada entrada);

  Future<Pedido?> actualizarPendiente(int id, PedidoEntrada entrada);

  Future<List<Pedido>> pendientes();

  Future<void> confirmarPedido(int idTemporal, Pedido sincronizado);

  /// Borra los pedidos guardados (se usa al cerrar sesión).
  Future<void> limpiar();
}