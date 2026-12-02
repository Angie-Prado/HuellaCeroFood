import 'package:equatable/equatable.dart';

import '../../core/resultado/resultado.dart';

class UsuarioSesion extends Equatable {
  const UsuarioSesion({required this.uid, required this.correo});

  final String uid;
  final String correo;

  @override
  List<Object?> get props => [uid, correo];
}

/// Sesión del usuario con Firebase Authentication.
abstract class AutenticacionRepositorio {
  UsuarioSesion? get usuarioActual;

  /// Emite la sesión actual y cada cambio (inicio o cierre de sesión).
  Stream<UsuarioSesion?> get sesion;

  Future<Resultado<UsuarioSesion>> iniciarSesion(String correo, String contrasena);

  Future<Resultado<UsuarioSesion>> registrar(String correo, String contrasena);

  Future<void> cerrarSesion();

  /// ID token vigente de Firebase para el encabezado `Authorization` de la API.
  Future<String?> obtenerToken();
}
