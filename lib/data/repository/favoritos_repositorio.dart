import '../../core/resultado/resultado.dart';

abstract class FavoritosRepositorio {
  /// Ids de locales favoritos (incluye cambios que aún no llegaron al servidor).
  Stream<Set<int>> get favoritos;

  Future<Resultado<void>> refrescar();

  /// Devuelve Exito(true) si el servidor confirmó, Exito(false) si quedó pendiente por falta de red.
  Future<Resultado<bool>> alternar(int localId);

  /// Envía los cambios hechos sin conexión. Devuelve cuántos se enviaron.
  Future<int> sincronizarPendientes();
}
