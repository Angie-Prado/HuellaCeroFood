import 'package:cloud_firestore/cloud_firestore.dart';

class FotoRegistrada {
  const FotoRegistrada({required this.url, required this.ruta});

  final String url;
  final String ruta;
}

/// Cloud Firestore: colección `fotos_producto/{productoId}` con la URL de la foto en Storage.
/// El servidor REST no guarda imágenes, así que este registro las asocia a cada producto.
class FotosProductoFirestore {
  FotosProductoFirestore({FirebaseFirestore? firestore})
      : _coleccion = (firestore ?? FirebaseFirestore.instance).collection('fotos_producto');

  final CollectionReference<Map<String, dynamic>> _coleccion;

  Future<void> guardar({
    required int productoId,
    required int localId,
    required String url,
    required String ruta,
    required String subidoPor,
  }) {
    return _coleccion.doc('$productoId').set({
      'productoId': productoId,
      'localId': localId,
      'url': url,
      'ruta': ruta,
      'subidoPor': subidoPor,
      'actualizadoEn': FieldValue.serverTimestamp(),
    });
  }

  Future<FotoRegistrada?> obtenerUna(int productoId) async {
    final doc = await _coleccion.doc('$productoId').get();
    return _aFoto(doc.data());
  }

  /// Lee varias fotos a la vez (Firestore admite hasta 30 valores por consulta `whereIn`).
  Future<Map<int, FotoRegistrada>> obtener(Iterable<int> productoIds) async {
    final ids = productoIds.toSet().toList();
    final resultado = <int, FotoRegistrada>{};
    for (var i = 0; i < ids.length; i += 30) {
      final grupo = ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30);
      final consulta = await _coleccion
          .where(FieldPath.documentId, whereIn: grupo.map((e) => '$e').toList())
          .get();
      for (final doc in consulta.docs) {
        final id = int.tryParse(doc.id);
        final foto = _aFoto(doc.data());
        if (id != null && foto != null) resultado[id] = foto;
      }
    }
    return resultado;
  }

  Future<void> eliminar(int productoId) => _coleccion.doc('$productoId').delete();

  FotoRegistrada? _aFoto(Map<String, dynamic>? datos) {
    final url = datos?['url'];
    final ruta = datos?['ruta'];
    if (url is! String || ruta is! String) return null;
    return FotoRegistrada(url: url, ruta: ruta);
  }
}
