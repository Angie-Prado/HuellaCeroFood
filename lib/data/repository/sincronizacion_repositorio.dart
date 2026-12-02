import 'dart:async';

import '../../core/conectividad/observador_conectividad.dart';
import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import '../../domain/pedidos/estado_pedido.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';
import '../local/cache_catalogo.dart';
import '../local/cache_pedidos.dart';
import '../remote/fuente_remota.dart';
import 'favoritos_repositorio.dart';

/// Orquestador de sincronización automática (Auto-Sync) para operaciones offline.
class SincronizacionRepositorio {
  SincronizacionRepositorio({
    required ObservadorConectividad conectividad,
    required FuenteRemota remota,
    required CacheCatalogo cacheCatalogo,
    required CachePedidos cachePedidos,
    required FavoritosRepositorio favoritos,
  })  : _conectividad = conectividad,
        _remota = remota,
        _cacheCatalogo = cacheCatalogo,
        _cachePedidos = cachePedidos,
        _favoritos = favoritos;

  final ObservadorConectividad _conectividad;
  final FuenteRemota _remota;
  final CacheCatalogo _cacheCatalogo;
  final CachePedidos _cachePedidos;
  final FavoritosRepositorio _favoritos;

  StreamSubscription<bool>? _suscripcion;
  bool _sincronizando = false;

  /// Inicia la escucha de reconexión y lanza una primera comprobación si hay red.
  void iniciar() {
    _suscripcion ??= _conectividad.cambios.listen((conectado) {
      if (conectado) {
        unawaited(sincronizarTodo());
      }
    });

    if (_conectividad.conectado) {
      unawaited(sincronizarTodo());
    }
  }

  /// Sincroniza todas las colas pendientes en SQLite hacia el servidor.
  Future<void> sincronizarTodo() async {
    if (_sincronizando) return;
    _sincronizando = true;
    try {
      await _favoritos.sincronizarPendientes();
      await _sincronizarProductos();
      await _sincronizarPedidos();
    } finally {
      _sincronizando = false;
    }
  }

  Future<void> _sincronizarProductos() async {
    final pendientes = await _cacheCatalogo.productosPendientes();
    for (final p in pendientes) {
      final entrada = ProductoEntrada(
        nombre: p.nombre,
        descripcion: p.descripcion,
        categoria: p.categoria,
        dieta: p.dieta,
        precioOriginalCentimos: p.precioOriginalCentimos,
        precioFinalCentimos: p.precioFinalCentimos,
        stock: p.stock,
        pesoGramos: p.pesoGramos,
      );

      // IDs negativos fueron creados offline; IDs positivos fueron editados offline.
      final r = p.id < 0
          ? await _remota.crearProducto(p.localId, entrada)
          : await _remota.actualizarProducto(p.localId, p.id, entrada);

      switch (r) {
        case Exito<Producto>(:final datos):
          await _cacheCatalogo.confirmarProducto(p.id, datos);
        case Fallo<Producto>(:final error):
          if (error.esDeRed) return; // Se detiene y reintentará en la próxima reconexión.
      }
    }
  }

  Future<void> _sincronizarPedidos() async {
    final pendientes = await _cachePedidos.pendientes();
    for (final p in pendientes) {
      // Caso 1: Pedido cancelado offline (solo aplica a pedidos existentes con id > 0)
      if (p.estado == EstadoPedido.cancelado && p.id > 0) {
        final rCancel = await _remota.cancelarPedido(p.id);
        switch (rCancel) {
          case Exito<void>():
            await _cachePedidos.confirmarPedido(p.id, p);
          case Fallo<void>(:final error):
            if (error.esDeRed) return;
        }
        continue;
      }

      // Caso 2: Pedido creado (id < 0) o editado (id > 0) offline
      final entrada = PedidoEntrada(
        cantidad: p.cantidad,
        tipoEntrega: p.tipoEntrega,
        direccionEntrega: p.direccionEntrega,
        comentario: p.comentario,
      );

      final r = p.id < 0
          ? await _remota.crearPedido(p.productoId, entrada)
          : await _remota.actualizarPedido(p.id, entrada);

      switch (r) {
        case Exito<Pedido>(:final datos):
          await _cachePedidos.confirmarPedido(p.id, datos);
        case Fallo<Pedido>(:final error):
          if (error.esDeRed) return;
      }
    }
  }

  Future<void> cerrar() async {
    await _suscripcion?.cancel();
    _suscripcion = null;
  }
}