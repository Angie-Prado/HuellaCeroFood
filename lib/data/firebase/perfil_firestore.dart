import 'package:cloud_firestore/cloud_firestore.dart';

/// Cloud Firestore: colección `usuarios/{uid}` con el perfil básico de cada cuenta.
class PerfilFirestore {
  PerfilFirestore({FirebaseFirestore? firestore})
      : _coleccion = (firestore ?? FirebaseFirestore.instance).collection('usuarios');

  final CollectionReference<Map<String, dynamic>> _coleccion;

  /// Crea o actualiza el perfil. [esNuevo] registra la fecha de creación una sola vez.
  Future<void> guardarPerfil({
    required String uid,
    required String correo,
    bool esNuevo = false,
  }) {
    return _coleccion.doc(uid).set({
      'correo': correo,
      'ultimoAcceso': FieldValue.serverTimestamp(),
      if (esNuevo) 'creadoEn': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
