import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

class FotoSubida {
  const FotoSubida({required this.ruta, required this.url});

  /// Ruta del objeto dentro del bucket (sirve para borrarlo después).
  final String ruta;
  final String url;
}

/// Firebase Storage: sube las fotos de los productos que publica el comercio.
class AlmacenamientoFotos {
  AlmacenamientoFotos({FirebaseStorage? storage}) : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<FotoSubida> subir({
    required String rutaArchivo,
    required int localId,
    required int productoId,
  }) async {
    final ruta = 'productos/$localId/${productoId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref(ruta);
    await ref.putFile(File(rutaArchivo), SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    return FotoSubida(ruta: ruta, url: url);
  }

  Future<void> eliminar(String ruta) => _storage.ref(ruta).delete();
}
