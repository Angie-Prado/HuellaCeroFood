import 'dart:async';

import '../../../core/resultado/resultado.dart';
import '../../../data/repository/autenticacion_repositorio.dart';
import '../base_view_model.dart';
import 'auth_ui_state.dart';

/// Inicio de sesión, registro y cierre de sesión con Firebase Authentication.
class AuthViewModel extends BaseViewModel {
  AuthViewModel(AutenticacionRepositorio repositorio)
      : _repositorio = repositorio,
        _estado = AuthUiState(sesion: repositorio.usuarioActual) {
    _suscripcion = _repositorio.sesion.listen((sesion) {
      _estado = _estado.copyWith(sesion: sesion);
      notifyListeners();
    });
  }

  final AutenticacionRepositorio _repositorio;
  late final StreamSubscription<UsuarioSesion?> _suscripcion;
  AuthUiState _estado;

  AuthUiState get estado => _estado;

  void alternarModo() {
    if (_estado.cargando) return;
    _estado = _estado.copyWith(registrar: !_estado.registrar, mensaje: null);
    notifyListeners();
  }

  Future<void> enviar(String correo, String contrasena) async {
    if (_estado.cargando) return;
    final correoLimpio = correo.trim();
    if (correoLimpio.isEmpty || contrasena.isEmpty) {
      _estado = _estado.copyWith(mensaje: 'Escribe tu correo y tu contraseña.');
      notifyListeners();
      return;
    }
    if (_estado.registrar && contrasena.length < 6) {
      _estado = _estado.copyWith(mensaje: 'La contraseña debe tener al menos 6 caracteres.');
      notifyListeners();
      return;
    }

    _estado = _estado.copyWith(cargando: true, mensaje: null);
    notifyListeners();

    final r = _estado.registrar
        ? await _repositorio.registrar(correoLimpio, contrasena)
        : await _repositorio.iniciarSesion(correoLimpio, contrasena);
    if (liberado) return;

    switch (r) {
      case Exito<UsuarioSesion>(:final datos):
        _estado = _estado.copyWith(cargando: false, sesion: datos, mensaje: null);
      case Fallo<UsuarioSesion>(:final error):
        _estado = _estado.copyWith(cargando: false, mensaje: error.mensajeUsuario);
    }
    notifyListeners();
  }

  Future<void> cerrarSesion() async {
    // 1. Cerramos la sesión en Firebase
    await _repositorio.cerrarSesion();

    // 2. Reseteamos el estado a los valores de fábrica
    if (!liberado) {
      _estado = _estado.copyWith(
        cargando: false, // Apaga el botón de carga
        mensaje: null,   // Limpia errores pasados
        sesion: null,    // Borra los datos del usuario
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }
}