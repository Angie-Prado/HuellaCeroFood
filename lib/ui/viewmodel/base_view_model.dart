import 'dart:async';

import 'package:flutter/foundation.dart';

import '../state/aviso.dart';

/// Base de los ViewModels (patrón MVVM con Provider).
/// - Un ViewModel es un `ChangeNotifier` que guarda un estado inmutable (UiState) y lo reemplaza
///   en cada cambio; la pantalla solo observa y envía eventos.
/// - [avisos] reemplaza al Channel de Kotlin: mensajes de una sola vez para mostrar en un SnackBar.
abstract class BaseViewModel extends ChangeNotifier {
  final StreamController<Aviso> _avisos = StreamController<Aviso>.broadcast();
  bool _liberado = false;

  /// `true` cuando el ViewModel ya se destruyó: las tareas asíncronas deben ignorar su resultado.
  bool get liberado => _liberado;

  Stream<Aviso> get avisos => _avisos.stream;

  @protected
  void emitirAviso(String texto, {bool esError = false}) {
    if (!_avisos.isClosed) _avisos.add(Aviso(texto, esError: esError));
  }

  @override
  void notifyListeners() {
    if (!_liberado) super.notifyListeners();
  }

  @override
  void dispose() {
    _liberado = true;
    _avisos.close();
    super.dispose();
  }
}
