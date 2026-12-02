/// Mensaje de una sola vez para el usuario (SnackBar) tras una acción.
class Aviso {
  const Aviso(this.texto, {this.esError = false});

  final String texto;
  final bool esError;
}

/// Valor centinela para `copyWith` de campos que admiten null:
/// `copyWith(edicion: null)` borra el campo y omitir el parámetro lo conserva.
const Object sinCambio = Object();
