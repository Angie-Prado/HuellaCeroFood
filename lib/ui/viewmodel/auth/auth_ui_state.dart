import '../../../data/repository/autenticacion_repositorio.dart';
import '../../state/aviso.dart';

class AuthUiState {
  const AuthUiState({
    this.sesion,
    this.registrar = false,
    this.cargando = false,
    this.mensaje,
  });

  /// Usuario con sesión iniciada; null muestra la pantalla de inicio de sesión.
  final UsuarioSesion? sesion;

  /// `true` = formulario de "Crear cuenta"; `false` = "Iniciar sesión".
  final bool registrar;
  final bool cargando;

  /// Mensaje de error bajo el formulario.
  final String? mensaje;

  AuthUiState copyWith({
    Object? sesion = sinCambio,
    bool? registrar,
    bool? cargando,
    Object? mensaje = sinCambio,
  }) =>
      AuthUiState(
        sesion: identical(sesion, sinCambio) ? this.sesion : sesion as UsuarioSesion?,
        registrar: registrar ?? this.registrar,
        cargando: cargando ?? this.cargando,
        mensaje: identical(mensaje, sinCambio) ? this.mensaje : mensaje as String?,
      );
}
