import 'package:flutter/foundation.dart' show setEquals;
import 'package:sqflite/sqflite.dart';

import 'cache_favoritos.dart';
import 'tabla_observable.dart';

class CacheFavoritosSqflite implements CacheFavoritos {
  CacheFavoritosSqflite(this._db) {
    _tabla = TablaObservable<Set<int>>(idsActuales);
  }

  final Database _db;
  late final TablaObservable<Set<int>> _tabla;

  @override
  Stream<Set<int>> observarIds() => _tabla.observar().distinct(setEquals);

  @override
  Future<Set<int>> idsActuales() async {
    final filas = await _db.query('favoritos', columns: ['localId'], where: 'favorito = 1');
    return filas.map((f) => f['localId']! as int).toSet();
  }

  @override
  Future<void> marcar(int localId, {required bool favorito, required bool pendiente}) async {
    await _db.insert(
      'favoritos',
      {'localId': localId, 'favorito': favorito ? 1 : 0, 'pendiente': pendiente ? 1 : 0},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _tabla.notificar();
  }

  @override
  Future<List<FavoritoPendiente>> pendientes() async {
    final filas = await _db.query('favoritos', where: 'pendiente = 1');
    return filas
        .map((f) => FavoritoPendiente(f['localId']! as int, (f['favorito']! as int) == 1))
        .toList();
  }

  Future<Map<String, Object?>?> _buscar(DatabaseExecutor ex, int localId) async {
    final filas = await ex.query('favoritos', where: 'localId = ?', whereArgs: [localId], limit: 1);
    return filas.isEmpty ? null : filas.first;
  }

  @override
  Future<void> confirmar(int localId) async {
    await _db.transaction((txn) async {
      final actual = await _buscar(txn, localId);
      if (actual == null) return;
      if ((actual['favorito']! as int) == 1) {
        await txn.update('favoritos', {'pendiente': 0}, where: 'localId = ?', whereArgs: [localId]);
      } else {
        await txn.delete('favoritos', where: 'localId = ?', whereArgs: [localId]);
      }
    });
    _tabla.notificar();
  }

  @override
  Future<void> descartar(int localId) async {
    await _db.transaction((txn) async {
      final actual = await _buscar(txn, localId);
      if (actual == null) return;
      // Se vuelve al estado anterior al cambio rechazado.
      if ((actual['favorito']! as int) == 1) {
        await txn.delete('favoritos', where: 'localId = ?', whereArgs: [localId]);
      } else {
        await txn.update(
          'favoritos',
          {'favorito': 1, 'pendiente': 0},
          where: 'localId = ?',
          whereArgs: [localId],
        );
      }
    });
    _tabla.notificar();
  }

  @override
  Future<void> reemplazarSincronizados(Set<int> ids) async {
    await _db.transaction((txn) async {
      final pendientes = (await txn.query('favoritos', columns: ['localId'], where: 'pendiente = 1'))
          .map((f) => f['localId']! as int)
          .toSet();
      await txn.delete('favoritos', where: 'pendiente = 0');
      final lote = txn.batch();
      for (final id in ids.where((e) => !pendientes.contains(e))) {
        lote.insert(
          'favoritos',
          {'localId': id, 'favorito': 1, 'pendiente': 0},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await lote.commit(noResult: true);
    });
    _tabla.notificar();
  }

  @override
  Future<void> limpiar() async {
    await _db.delete('favoritos');
    _tabla.notificar();
  }
}
