import 'package:firebase_auth/firebase_auth.dart';

import '../../core/resultado/app_error.dart';
import '../../core/resultado/resultado.dart';
import '../firebase/perfil_firestore.dart';
import 'autenticacion_repositorio.dart';

class AutenticacionRepositorioImpl implements AutenticacionRepositorio {
  AutenticacionRepositorioImpl(
    this._perfiles, {
    FirebaseAuth? auth,
    Future<void> Function()? alCerrarSesion,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _alCerrarSesion = alCerrarSesion;

  final PerfilFirestore _perfiles;
  final FirebaseAuth _auth;

  /// Limpia los datos del usuario guardados en el teléfono (pedidos y favoritos).
  final Future<void> Function()? _alCerrarSesion;

  UsuarioSesion? _aSesion(User? usuario) =>
      usuario == null ? null : UsuarioSesion(uid: usuario.uid, correo: usuario.email ?? '');

  @override
  UsuarioSesion? get usuarioActual => _aSesion(_auth.currentUser);

  @override
  Stream<UsuarioSesion?> get sesion => _auth.authStateChanges().map(_aSesion);

  @override
  Future<Resultado<UsuarioSesion>> iniciarSesion(String correo, String contrasena) =>
      _autenticar(
        () => _auth.signInWithEmailAndPassword(email: correo, password: contrasena),
        esNuevo: false,
      );

  @override
  Future<Resultado<UsuarioSesion>> registrar(String correo, String contrasena) => _autenticar(
        () => _auth.createUserWithEmailAndPassword(email: correo, password: contrasena),
        esNuevo: true,
      );

  Future<Resultado<UsuarioSesion>> _autenticar(
    Future<UserCredential> Function() operacion, {
    required bool esNuevo,
  }) async {
    try {
      final credencial = await operacion();
      final sesion = _aSesion(credencial.user);
      if (sesion == null) return const Fallo<UsuarioSesion>(ErrorDesconocido('Sin usuario'));
      try {
        // El perfil en Firestore es secundario: si falla, la sesión sigue siendo válida.
        await _perfiles.guardarPerfil(uid: sesion.uid, correo: sesion.correo, esNuevo: esNuevo);
      } catch (_) {}
      return Exito<UsuarioSesion>(sesion);
    } on FirebaseAuthException catch (e) {
      return Fallo<UsuarioSesion>(_traducir(e));
    } catch (e) {
      return Fallo<UsuarioSesion>(ErrorDesconocido(e.toString()));
    }
  }

  AppError _traducir(FirebaseAuthException e) => switch (e.code) {
        'invalid-email' => const ErrorAutenticacion('Revisa el correo electrónico.'),
        'user-disabled' => const ErrorAutenticacion('Esta cuenta está deshabilitada.'),
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          const ErrorAutenticacion('Correo o contraseña incorrectos.'),
        'email-already-in-use' =>
          const ErrorAutenticacion('Ese correo ya tiene una cuenta. Inicia sesión.'),
        'weak-password' =>
          const ErrorAutenticacion('La contraseña debe tener al menos 6 caracteres.'),
        'too-many-requests' =>
          const ErrorAutenticacion('Demasiados intentos. Espera unos minutos e inténtalo de nuevo.'),
        'network-request-failed' => const ErrorSinConexion(),
        _ => const ErrorAutenticacion(
            'No se pudo completar la operación. Verifica tus datos e inténtalo nuevamente.',
          ),
      };

  @override
  Future<void> cerrarSesion() async {
    await _alCerrarSesion?.call();
    await _auth.signOut();
  }

  @override
  Future<String?> obtenerToken() async => _auth.currentUser?.getIdToken();
}
