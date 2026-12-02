import 'package:sqflite/sqflite.dart';

import '../../domain/catalogo/filtro_catalogo.dart';
import '../../domain/catalogo/local.dart';
import '../../domain/catalogo/producto.dart';
import '../../domain/comercio/producto_entrada.dart';
import 'cache_catalogo.dart';
typedef FilaSqlite = Map<String, Object?>;
class CacheCatalogoSqflite implements CacheCatalogo {
  CacheCatalogoSqflite(this._db);

  final Database _db;

  Map<String, Object?> _filaProducto(Producto p, {int pendiente = 0}) => {
    'id': p.id,
    'localId': p.localId,
    'localNombre': p.localNombre,
    'nombre': p.nombre,
    'descripcion': p.descripcion,
    'categoria': p.categoria,
    'dieta': p.dieta,
    'precioOriginalCentimos': p.precioOriginalCentimos,
    'precioFinalCentimos': p.precioFinalCentimos,
    'descuentoPorcentaje': p.descuentoPorcentaje,
    'stock': p.stock,
    'pesoGramos': p.pesoGramos,
    'actualizadoEn': p.actualizadoEn,
    'pendiente': pendiente,
  };

  Producto _producto(Map<String, Object?> f) => Producto(
    id: f['id']! as int,
    localId: f['localId']! as int,
    localNombre: f['localNombre']! as String,
    nombre: f['nombre']! as String,
    descripcion: f['descripcion']! as String,
    categoria: f['categoria']! as String,
    dieta: f['dieta']! as String,
    precioOriginalCentimos: f['precioOriginalCentimos']! as int,
    precioFinalCentimos: f['precioFinalCentimos']! as int,
    descuentoPorcentaje: f['descuentoPorcentaje']! as int,
    stock: f['stock']! as int,
    pesoGramos: f['pesoGramos']! as int,
    actualizadoEn: f['actualizadoEn']! as String,
  );

  Map<String, Object?> _filaLocal(Local l) => {
    'id': l.id,
    'nombre': l.nombre,
    'direccion': l.direccion,
    'horario': l.horario,
    'categoria': l.categoria,
    'productosActivos': l.productosActivos,
    'latitud': l.latitud,
    'longitud': l.longitud,
  };

  Local _local(Map<String, Object?> f) => Local(
    id: f['id']! as int,
    nombre: f['nombre']! as String,
    direccion: f['direccion']! as String,
    horario: f['horario']! as String,
    categoria: f['categoria']! as String,
    productosActivos: f['productosActivos']! as int,
    latitud: f['latitud'] as double?,
    longitud: f['longitud'] as double?,
  );

  Future<List<FilaSqlite>> _consultar(DatabaseExecutor ex, FiltroCatalogo filtro) {
    final condiciones = <String>[];
    final args = <Object?>[];
    if (filtro.categoria != null) {
      condiciones.add('categoria = ?');
      args.add(filtro.categoria);
    }
    if (filtro.dieta != null) {
      condiciones.add('dieta = ?');
      args.add(filtro.dieta);
    }
    if (filtro.localId != null) {
      condiciones.add('localId = ?');
      args.add(filtro.localId);
    }
    return ex.query(
      'productos',
      where: condiciones.isEmpty ? null : condiciones.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'actualizadoEn DESC, id DESC',
    );
  }

  void _insertar(Batch lote, List<Producto> items, {int pendiente = 0}) {
    for (final p in items) {
      lote.insert(
        'productos',
        _filaProducto(p, pendiente: pendiente),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  @override
  Future<void> guardarProductos(List<Producto> items) async {
    final lote = _db.batch();
    _insertar(lote, items, pendiente: 0);
    await lote.commit(noResult: true);
  }

  @override
  Future<void> reemplazarProductos(FiltroCatalogo filtro, List<Producto> items) {
    return _db.transaction((txn) async {
      final recibidos = items.map((e) => e.id).toSet();
      final existentes = await _consultar(txn, filtro);
      final lote = txn.batch();
      for (final fila in existentes) {
        final id = fila['id']! as int;
        final stock = fila['stock']! as int;
        final pendiente = (fila['pendiente'] as int?) ?? 0;
        if (pendiente == 0 && !recibidos.contains(id) && stock > 0) {
          lote.update('productos', {'stock': 0}, where: 'id = ?', whereArgs: [id]);
        }
      }
      _insertar(lote, items, pendiente: 0);
      await lote.commit(noResult: true);
    });
  }

  @override
  Future<List<Producto>> productos(FiltroCatalogo filtro) async =>
      (await _consultar(_db, filtro)).map(_producto).toList();

  @override
  Future<Producto?> producto(int id) async {
    final filas = await _db.query('productos', where: 'id = ?', whereArgs: [id], limit: 1);
    return filas.isEmpty ? null : _producto(filas.first);
  }

  @override
  Future<void> eliminarProducto(int id) async {
    await _db.delete('productos', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<Producto>> productosDeLocal(int localId) => productos(FiltroCatalogo(localId: localId));

  @override
  Future<void> reemplazarProductosDeLocal(int localId, List<Producto> items) {
    return _db.transaction((txn) async {
      // No borramos los que aún tienen pendiente = 1 esperando conexión
      await txn.delete('productos', where: 'localId = ? AND pendiente = 0', whereArgs: [localId]);
      final lote = txn.batch();
      _insertar(lote, items, pendiente: 0);
      await lote.commit(noResult: true);
    });
  }

  @override
  Future<void> guardarLocales(List<Local> items) async {
    final lote = _db.batch();
    for (final l in items) {
      lote.insert('locales', _filaLocal(l), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await lote.commit(noResult: true);
  }

  @override
  Future<List<Local>> locales() async =>
      (await _db.query('locales', orderBy: 'nombre')).map(_local).toList();

  // --- IMPLEMENTACIÓN MODO OFFLINE (COMERCIO) ---

  @override
  Future<Producto?> guardarProductoPendiente(int localId, ProductoEntrada entrada) async {
    final localesEnCache = await _db.query('locales', where: 'id = ?', whereArgs: [localId], limit: 1);
    final localNombre = localesEnCache.isNotEmpty
        ? localesEnCache.first['nombre']! as String
        : 'Mi Comercio';

    final descuento = entrada.precioOriginalCentimos > 0
        ? (((entrada.precioOriginalCentimos - entrada.precioFinalCentimos) /
        entrada.precioOriginalCentimos) *
        100)
        .round()
        : 0;

    final tempId = -DateTime.now().millisecondsSinceEpoch;
    final nuevo = Producto(
      id: tempId,
      localId: localId,
      localNombre: localNombre,
      nombre: entrada.nombre,
      descripcion: entrada.descripcion,
      categoria: entrada.categoria,
      dieta: entrada.dieta,
      precioOriginalCentimos: entrada.precioOriginalCentimos,
      precioFinalCentimos: entrada.precioFinalCentimos,
      descuentoPorcentaje: descuento,
      stock: entrada.stock,
      pesoGramos: entrada.pesoGramos,
      actualizadoEn: DateTime.now().toIso8601String(),
    );

    await _db.insert(
      'productos',
      _filaProducto(nuevo, pendiente: 1),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return nuevo;
  }

  @override
  Future<Producto?> actualizarProductoPendiente(int localId, int id, ProductoEntrada entrada) async {
    final previo = await producto(id);
    if (previo == null) return null;

    final descuento = entrada.precioOriginalCentimos > 0
        ? (((entrada.precioOriginalCentimos - entrada.precioFinalCentimos) /
        entrada.precioOriginalCentimos) *
        100)
        .round()
        : 0;

    final actualizado = Producto(
      id: id,
      localId: localId,
      localNombre: previo.localNombre,
      nombre: entrada.nombre,
      descripcion: entrada.descripcion,
      categoria: entrada.categoria,
      dieta: entrada.dieta,
      precioOriginalCentimos: entrada.precioOriginalCentimos,
      precioFinalCentimos: entrada.precioFinalCentimos,
      descuentoPorcentaje: descuento,
      stock: entrada.stock,
      pesoGramos: entrada.pesoGramos,
      actualizadoEn: DateTime.now().toIso8601String(),
    );

    await _db.insert(
      'productos',
      _filaProducto(actualizado, pendiente: 1),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return actualizado;
  }

  @override
  Future<List<Producto>> productosPendientes() async {
    final filas = await _db.query('productos', where: 'pendiente = 1');
    return filas.map(_producto).toList();
  }

  @override
  Future<void> confirmarProducto(int idTemporal, Producto sincronizado) async {
    await _db.transaction((txn) async {
      if (idTemporal != sincronizado.id) {
        await txn.delete('productos', where: 'id = ?', whereArgs: [idTemporal]);
      }
      await txn.insert(
        'productos',
        _filaProducto(sincronizado, pendiente: 0),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}