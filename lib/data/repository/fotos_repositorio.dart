import '../../core/resultado/resultado.dart';

/// Fotos de los productos: archivo en Firebase Storage + registro en Cloud Firestore.
abstract class FotosRepositorio {
  /// URLs de las fotos de esos productos. Es opcional: si no hay red o falla, devuelve un mapa
  /// vacío y la UI muestra la foto de referencia incluida en la app.
  Future<Map<int, String>> urlsDe(Iterable<int> productoIds);

  /// Sube la imagen a Storage, guarda su URL en Firestore y devuelve la URL.
  Future<Resultado<String>> subir({
    required String rutaArchivo,
    required int localId,
    required int productoId,
  });

  /// Borra la foto de Storage y su registro. No lanza errores.
  Future<void> eliminar(int productoId);
}
