import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../core/resultado/app_error.dart';
import '../../core/resultado/resultado.dart';
import '../firebase/almacenamiento_fotos.dart';
import '../firebase/fotos_producto_firestore.dart';
import 'autenticacion_repositorio.dart';
import 'fotos_repositorio.dart';

class FotosRepositorioImpl implements FotosRepositorio {
  FotosRepositorioImpl(this._almacenamiento, this._registro, this._autenticacion);

  final AlmacenamientoFotos _almacenamiento;
  final FotosProductoFirestore _registro;
  final AutenticacionRepositorio _autenticacion;

  @override
  Future<Map<int, String>> urlsDe(Iterable<int> productoIds) async {
    if (productoIds.isEmpty) return const {};
    try {
      final fotos = await _registro.obtener(productoIds).timeout(const Duration(seconds: 8));
      return fotos.map((id, foto) => MapEntry(id, foto.url));
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<Resultado<String>> subir({
    required String rutaArchivo,
    required int localId,
    required int productoId,
  }) async {
    try {
      FotoRegistrada? previa;
      try {
        previa = await _registro.obtenerUna(productoId);
      } catch (_) {
        previa = null;
      }
      final foto = await _almacenamiento.subir(
        rutaArchivo: rutaArchivo,
        localId: localId,
        productoId: productoId,
      );
      await _registro.guardar(
        productoId: productoId,
        localId: localId,
        url: foto.url,
        ruta: foto.ruta,
        subidoPor: _autenticacion.usuarioActual?.uid ?? '',
      );
      if (previa != null) {
        // La foto anterior ya no se usa; si no se puede borrar no es un error para el usuario.
        unawaited(_almacenamiento.eliminar(previa.ruta).catchError((Object _) {}));
      }
      return Exito<String>(foto.url);
    } on FirebaseException catch (e) {
      if (e.code == 'network-request-failed' || e.code == 'unavailable') {
        return const Fallo<String>(ErrorSinConexion());
      }
      return Fallo<String>(ErrorDesconocido(e.message));
    } catch (e) {
      return Fallo<String>(ErrorDesconocido(e.toString()));
    }
  }

  @override
  Future<void> eliminar(int productoId) async {
    try {
      final foto = await _registro.obtenerUna(productoId);
      if (foto != null) await _almacenamiento.eliminar(foto.ruta);
      await _registro.eliminar(productoId);
    } catch (_) {
      // Es limpieza opcional: el producto ya se retiró del catálogo.
    }
  }
}
