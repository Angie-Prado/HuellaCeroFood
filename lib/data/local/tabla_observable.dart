import 'dart:async';

/// Convierte "leer una tabla" en un Stream que se vuelve a emitir cada vez que se llama a
/// [notificar] (equivalente a los Flow de Room). Cada llamada a [observar] crea un stream nuevo.
class TablaObservable<T> {
  TablaObservable(this._leer);

  final Future<T> Function() _leer;
  final StreamController<void> _cambios = StreamController<void>.broadcast();

  void notificar() => _cambios.add(null);

  Stream<T> observar() {
    late final StreamController<T> controlador;
    StreamSubscription<void>? suscripcion;

    Future<void> emitir() async {
      try {
        final valor = await _leer();
        if (!controlador.isClosed) controlador.add(valor);
      } catch (e, s) {
        if (!controlador.isClosed) controlador.addError(e, s);
      }
    }

    controlador = StreamController<T>(
      onListen: () {
        // Primero se escuchan los cambios y luego se lee, para no perder ninguno.
        suscripcion = _cambios.stream.listen((_) => emitir());
        emitir();
      },
      onCancel: () async {
        await suscripcion?.cancel();
      },
    );
    return controlador.stream;
  }
}
