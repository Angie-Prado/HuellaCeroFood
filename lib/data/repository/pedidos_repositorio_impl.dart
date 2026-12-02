import '../../core/conectividad/con_reintento.dart';
import '../../core/resultado/resultado.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';
import '../local/cache_pedidos.dart';
import '../remote/fuente_remota.dart';
import 'pedidos_repositorio.dart';

class PedidosRepositorioImpl implements PedidosRepositorio {
  PedidosRepositorioImpl(this._remota, this._cache, {Espera esperar = esperaReal})
      : _esperar = esperar;

  final FuenteRemota _remota;
  final CachePedidos _cache;
  final Espera _esperar;

  @override
  Stream<List<Pedido>> get pedidos => _cache.observar();

  @override
  Future<Resultado<void>> refrescar() async {
    final r = await conReintento(_remota.pedidos, esperar: _esperar);
    if (r is Exito<List<Pedido>>) await _cache.reemplazarTodos(r.datos);
    return r.map<void>((_) {});
  }

  @override
  Future<Resultado<Pedido>> crear(int productoId, PedidoEntrada entrada) async {
    final r = await _remota.crearPedido(productoId, entrada);
    if (r is Exito<Pedido>) {
      await _cache.guardar(r.datos, pendiente: false);
      return r;
    }

    // FALLBACK OFFLINE: Si el servidor cayó o no hay red, se guarda localmente como pendiente
    final pedidoOffline = await _cache.guardarPendiente(productoId, entrada);
    if (pedidoOffline != null) {
      return Exito(pedidoOffline);
    }
    return r;
  }

  @override
  Future<Resultado<Pedido>> actualizar(int id, PedidoEntrada entrada) async {
    final r = await _remota.actualizarPedido(id, entrada);
    if (r is Exito<Pedido>) {
      await _cache.guardar(r.datos, pendiente: false);
      return r;
    }

    // FALLBACK OFFLINE: Actualiza en SQLite y marca pendiente = 1
    final actualizadoOffline = await _cache.actualizarPendiente(id, entrada);
    if (actualizadoOffline != null) {
      return Exito(actualizadoOffline);
    }
    return r;
  }

  @override
  Future<Resultado<void>> cancelar(int id) async {
    final r = await _remota.cancelarPedido(id);
    if (r is Exito<void>) {
      await _cache.marcarCancelado(id, pendiente: false);
      return r;
    }

    // FALLBACK OFFLINE: Marca cancelado en SQLite con pendiente = 1 para sincronizar después
    await _cache.marcarCancelado(id, pendiente: true);
    return const Exito(null);
  }
}