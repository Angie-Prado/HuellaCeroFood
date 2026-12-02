import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/local/cache_favoritos.dart';
import 'package:huella_t3/data/repository/favoritos_repositorio_impl.dart';
import 'package:huella_t3/domain/catalogo/local.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockFuenteRemota remota;
  late MockCacheFavoritos cache;
  late FavoritosRepositorioImpl repositorio;

  const sinConexion = ErrorSinConexion();
  const rechazo = ErrorHttp(status: 404, codigo: 'NOT_FOUND', mensaje: 'El local no existe');

  setUp(() {
    remota = MockFuenteRemota();
    cache = MockCacheFavoritos();
    repositorio = FavoritosRepositorioImpl(remota, cache);
  });

  group('alternar', () {
    test('agrega un favorito: cambia al instante y se confirma con el servidor', () async {
      when(cache.idsActuales()).thenAnswer((_) async => <int>{});
      when(remota.agregarFavorito(10)).thenAnswer((_) async => const Exito<void>(null));

      final r = await repositorio.alternar(10);

      expect(r.datosONull, isTrue);
      verify(cache.marcar(10, favorito: true, pendiente: true)).called(1);
      verify(cache.confirmar(10)).called(1);
    });

    test('quita un favorito que ya estaba marcado', () async {
      when(cache.idsActuales()).thenAnswer((_) async => <int>{10});
      when(remota.quitarFavorito(10)).thenAnswer((_) async => const Exito<void>(null));

      await repositorio.alternar(10);

      verify(cache.marcar(10, favorito: false, pendiente: true)).called(1);
      verify(remota.quitarFavorito(10)).called(1);
    });

    test('sin conexión queda pendiente y devuelve false (sin error)', () async {
      when(cache.idsActuales()).thenAnswer((_) async => <int>{});
      when(remota.agregarFavorito(10)).thenAnswer((_) async => const Fallo<void>(sinConexion));

      final r = await repositorio.alternar(10);

      expect(r.datosONull, isFalse);
      verifyNever(cache.confirmar(10));
      verifyNever(cache.descartar(10));
    });

    test('si el servidor lo rechaza, descarta el cambio local y devuelve el error', () async {
      when(cache.idsActuales()).thenAnswer((_) async => <int>{});
      when(remota.agregarFavorito(10)).thenAnswer((_) async => const Fallo<void>(rechazo));

      final r = await repositorio.alternar(10);

      expect(r.errorONull, rechazo);
      verify(cache.descartar(10)).called(1);
    });
  });

  group('sincronizarPendientes', () {
    test('envía todos los cambios pendientes y los confirma', () async {
      when(cache.pendientes()).thenAnswer((_) async => [
            const FavoritoPendiente(10, true),
            const FavoritoPendiente(11, false),
          ]);
      when(remota.agregarFavorito(10)).thenAnswer((_) async => const Exito<void>(null));
      when(remota.quitarFavorito(11)).thenAnswer((_) async => const Exito<void>(null));

      final enviados = await repositorio.sincronizarPendientes();

      expect(enviados, 2);
      verify(cache.confirmar(10)).called(1);
      verify(cache.confirmar(11)).called(1);
    });

    test('se detiene al primer error de red y conserva el resto', () async {
      when(cache.pendientes()).thenAnswer((_) async => [
            const FavoritoPendiente(10, true),
            const FavoritoPendiente(11, true),
          ]);
      when(remota.agregarFavorito(10)).thenAnswer((_) async => const Fallo<void>(sinConexion));

      final enviados = await repositorio.sincronizarPendientes();

      expect(enviados, 0);
      verifyNever(remota.agregarFavorito(11));
    });

    test('descarta el cambio que el servidor rechaza y sigue con los demás', () async {
      when(cache.pendientes()).thenAnswer((_) async => [
            const FavoritoPendiente(10, true),
            const FavoritoPendiente(11, true),
          ]);
      when(remota.agregarFavorito(10)).thenAnswer((_) async => const Fallo<void>(rechazo));
      when(remota.agregarFavorito(11)).thenAnswer((_) async => const Exito<void>(null));

      final enviados = await repositorio.sincronizarPendientes();

      expect(enviados, 1);
      verify(cache.descartar(10)).called(1);
      verify(cache.confirmar(11)).called(1);
    });
  });

  group('refrescar', () {
    test('sustituye los favoritos sincronizados por los del servidor', () async {
      when(remota.favoritos()).thenAnswer((_) async => Exito([localPrueba(id: 10), localPrueba(id: 12)]));

      final r = await repositorio.refrescar();

      expect(r, isA<Exito<void>>());
      verify(cache.reemplazarSincronizados({10, 12})).called(1);
    });

    test('si falla, no modifica la copia local', () async {
      when(remota.favoritos()).thenAnswer((_) async => const Fallo<List<Local>>(sinConexion));

      final r = await repositorio.refrescar();

      expect(r.errorONull, sinConexion);
      verifyNever(cache.reemplazarSincronizados(any));
    });
  });
}
