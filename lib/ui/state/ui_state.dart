import '../../core/resultado/app_error.dart';

/// Estado de una pantalla que carga datos. Cada ViewModel lo expone y la UI dibuja
/// exactamente un caso: cargando, contenido, vacío o error.
sealed class UiState<T> {
  const UiState();
}

class UiCargando<T> extends UiState<T> {
  const UiCargando();
}

/// Datos listos. [desdeCache] indica que se muestran datos guardados porque no hubo conexión;
/// la UI lo comunica para no presentar información desactualizada como actual.
class UiExito<T> extends UiState<T> {
  const UiExito(this.datos, {this.desdeCache = false});

  final T datos;
  final bool desdeCache;
}

/// La consulta funcionó pero no hay elementos que mostrar.
class UiVacio<T> extends UiState<T> {
  const UiVacio({this.desdeCache = false});

  final bool desdeCache;
}

/// No se pudo cargar y no hay copia local. Si [error] es de red, la UI ofrece reintentar.
class UiError<T> extends UiState<T> {
  const UiError(this.error);

  final AppError error;
}
