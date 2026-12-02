import 'package:sqflite/sqflite.dart';

import '../../domain/pedidos/estado_pedido.dart';
import '../../domain/pedidos/pedido.dart';
import '../../domain/pedidos/pedido_entrada.dart';
import '../../domain/pedidos/tipo_entrega.dart';
import 'cache_pedidos.dart';
import 'tabla_observable.dart';

class CachePedidosSqflite implements CachePedidos {
  CachePedidosSqflite(this._db) {
    _tabla = TablaObservable<List<Pedido>>(_leer);
  }

  final Database _db;
  late final TablaObservable<List<Pedido>> _tabla;

  Map<String, Object?> _fila(Pedido p, {bool pendiente = false}) => {
    'id': p.id,
    'productoId': p.productoId,
    'productoNombre': p.productoNombre,
    'localId': p.localId,
    'localNombre': p.localNombre,
    'cantidad': p.cantidad,
    'precioUnitarioCentimos': p.precioUnitarioCentimos,
    'totalCentimos': p.totalCentimos,
    'tipoEntrega': p.tipoEntrega.codigo,
    'direccionEntrega': p.direccionEntrega,
    'comentario': p.comentario,
    'estado': p.estado.codigo,
    'creadoEn': p.creadoEn,
    'pendiente': pendiente ? 1 : 0,
  };

  Pedido _pedido(Map<String, Object?> f) => Pedido(
    id: f['id']! as int,
    productoId: f['productoId']! as int,
    productoNombre: f['productoNombre']! as String,
    localId: f['localId']! as int,
    localNombre: f['localNombre']! as String,
    cantidad: f['cantidad']! as int,
    precioUnitarioCentimos: f['precioUnitarioCentimos']! as int,
    totalCentimos: f['totalCentimos']! as int,
    tipoEntrega: TipoEntrega.desde(f['tipoEntrega'] as String?),
    direccionEntrega: f['direccionEntrega'] as String?,
    comentario: f['comentario']! as String,
    estado: EstadoPedido.desde(f['estado'] as String?),
    creadoEn: f['creadoEn']! as String,
  );

  Future<List<Pedido>> _leer() async {
    final filas = await _db.query('pedidos', orderBy: 'creadoEn DESC, id DESC');
    return filas.map(_pedido).toList();
  }

  @override
  Stream<List<Pedido>> observar() => _tabla.observar();

  @override
  Future<void> reemplazarTodos(List<Pedido> items) async {
    await _db.transaction((txn) async {
      // Conserva los pedidos pendientes hechos offline hasta que se sincronicen
      await txn.delete('pedidos', where: 'pendiente = 0');
      final lote = txn.batch();
      for (final p in items) {
        lote.insert(
          'pedidos',
          _fila(p, pendiente: false),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await lote.commit(noResult: true);
    });
    _tabla.notificar();
  }

  @override
  Future<void> guardar(Pedido pedido, {bool pendiente = false}) async {
    await _db.insert(
      'pedidos',
      _fila(pedido, pendiente: pendiente),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _tabla.notificar();
  }

  @override
  Future<void> marcarCancelado(int id, {bool pendiente = false}) async {
    await _db.update(
      'pedidos',
      {
        'estado': EstadoPedido.cancelado.codigo,
        'pendiente': pendiente ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    _tabla.notificar();
  }

  // --- IMPLEMENTACIÓN MODO OFFLINE (PEDIDOS) ---

  @override
  Future<Pedido?> guardarPendiente(int productoId, PedidoEntrada entrada) async {
    final filasProd = await _db.query(
      'productos',
      where: 'id = ?',
      whereArgs: [productoId],
      limit: 1,
    );
    if (filasProd.isEmpty) return null;

    final prod = filasProd.first;
    final precioUnitario = prod['precioFinalCentimos']! as int;
    final tempId = -DateTime.now().millisecondsSinceEpoch;

    final nuevo = Pedido(
      id: tempId,
      productoId: productoId,
      productoNombre: prod['nombre']! as String,
      localId: prod['localId']! as int,
      localNombre: prod['localNombre']! as String,
      cantidad: entrada.cantidad,
      precioUnitarioCentimos: precioUnitario,
      totalCentimos: precioUnitario * entrada.cantidad,
      tipoEntrega: entrada.tipoEntrega,
      direccionEntrega: entrada.direccionEntrega,
      comentario: entrada.comentario,
      estado: EstadoPedido.values.first,
      creadoEn: DateTime.now().toIso8601String(),
    );

    await guardar(nuevo, pendiente: true);
    return nuevo;
  }

  @override
  Future<Pedido?> actualizarPendiente(int id, PedidoEntrada entrada) async {
    final filas = await _db.query('pedidos', where: 'id = ?', whereArgs: [id], limit: 1);
    if (filas.isEmpty) return null;

    final previo = _pedido(filas.first);
    final actualizado = Pedido(
      id: previo.id,
      productoId: previo.productoId,
      productoNombre: previo.productoNombre,
      localId: previo.localId,
      localNombre: previo.localNombre,
      cantidad: entrada.cantidad,
      precioUnitarioCentimos: previo.precioUnitarioCentimos,
      totalCentimos: previo.precioUnitarioCentimos * entrada.cantidad,
      tipoEntrega: entrada.tipoEntrega,
      direccionEntrega: entrada.direccionEntrega,
      comentario: entrada.comentario,
      estado: previo.estado,
      creadoEn: previo.creadoEn,
    );

    await guardar(actualizado, pendiente: true);
    return actualizado;
  }

  @override
  Future<List<Pedido>> pendientes() async {
    final filas = await _db.query('pedidos', where: 'pendiente = 1');
    return filas.map(_pedido).toList();
  }

  @override
  Future<void> confirmarPedido(int idTemporal, Pedido sincronizado) async {
    await _db.transaction((txn) async {
      if (idTemporal != sincronizado.id) {
        await txn.delete('pedidos', where: 'id = ?', whereArgs: [idTemporal]);
      }
      await txn.insert(
        'pedidos',
        _fila(sincronizado, pendiente: false),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    _tabla.notificar();
  }

  @override
  Future<void> limpiar() async {
    await _db.delete('pedidos');
    _tabla.notificar();
  }
}