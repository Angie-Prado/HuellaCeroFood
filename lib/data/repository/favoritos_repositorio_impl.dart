import '../../core/resultado/resultado.dart';
import '../../domain/catalogo/local.dart';
import '../local/cache_favoritos.dart';
import '../remote/fuente_remota.dart';
import 'favoritos_repositorio.dart';

class FavoritosRepositorioImpl implements FavoritosRepositorio {
  FavoritosRepositorioImpl(this._remota, this._cache);

  final FuenteRemota _remota;
  final CacheFavoritos _cache;

  @override
  Stream<Set<int>> get favoritos => _cache.observarIds();

  @override
  Future<Resultado<void>> refrescar() async {
    await sincronizarPendientes();
    final r = await _remota.favoritos();
    if (r is Exito<List<Local>>) {
      await _cache.reemplazarSincronizados(r.datos.map((e) => e.id).toSet());
    }
    return r.map<void>((_) {});
  }

  @override
  Future<Resultado<bool>> alternar(int localId) async {
    final deseado = !(await _cache.idsActuales()).contains(localId);
    await _cache.marcar(localId, favorito: deseado, pendiente: true); // La UI cambia al instante.
    final r = await _enviar(localId, deseado);
    switch (r) {
      case Exito<void>():
        await _cache.confirmar(localId);
        return const Exito<bool>(true);
      case Fallo<void>(:final error):
        if (error.esDeRed) return const Exito<bool>(false); // Se enviará al reconectar.
        await _cache.descartar(localId);
        return Fallo<bool>(error);
    }
  }

  @override
  Future<int> sincronizarPendientes() async {
    var enviados = 0;
    for (final p in await _cache.pendientes()) {
      final r = await _enviar(p.localId, p.favorito);
      switch (r) {
        case Exito<void>():
          await _cache.confirmar(p.localId);
          enviados++;
        case Fallo<void>(:final error):
          if (error.esDeRed) return enviados;
          await _cache.descartar(p.localId);
      }
    }
    return enviados;
  }

  Future<Resultado<void>> _enviar(int localId, bool favorito) =>
      favorito ? _remota.agregarFavorito(localId) : _remota.quitarFavorito(localId);
}
