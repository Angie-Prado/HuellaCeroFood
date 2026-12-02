import 'package:equatable/equatable.dart';

/// Operación de favorito registrada sin conexión, pendiente de enviar al servidor.
class FavoritoPendiente extends Equatable {
  const FavoritoPendiente(this.localId, this.favorito);

  final int localId;
  final bool favorito;

  @override
  List<Object?> get props => [localId, favorito];
}

abstract class CacheFavoritos {
  /// Ids de locales favoritos tal como los ve el usuario (incluye cambios aún no enviados).
  Stream<Set<int>> observarIds();

  Future<Set<int>> idsActuales();

  Future<void> marcar(int localId, {required bool favorito, required bool pendiente});

  Future<List<FavoritoPendiente>> pendientes();

  /// El servidor aceptó el cambio: deja de estar pendiente (o se borra si era una baja).
  Future<void> confirmar(int localId);

  /// Descarta un cambio local que el servidor rechazó.
  Future<void> descartar(int localId);

  /// Sustituye los favoritos sincronizados por los del servidor, conservando los pendientes.
  Future<void> reemplazarSincronizados(Set<int> ids);

  /// Borra los favoritos guardados (se usa al cerrar sesión).
  Future<void> limpiar();
}
