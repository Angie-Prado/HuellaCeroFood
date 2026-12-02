import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/repository/catalogo_repositorio_impl.dart';
import 'package:huella_t3/domain/catalogo/filtro_catalogo.dart';
import 'package:huella_t3/data/repository/con_origen.dart';
import 'package:huella_t3/domain/catalogo/local.dart';
import 'package:huella_t3/domain/catalogo/pagina_productos.dart';
import 'package:huella_t3/domain/catalogo/producto.dart';
import 'package:huella_t3/domain/origen.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockFuenteRemota remota;
  late MockCacheCatalogo cache;
  late CatalogoRepositorioImpl repositorio;

  const filtro = FiltroCatalogo();
  const sinConexion = Fallo<PaginaProductos>(ErrorSinConexion());

  setUp(() {
    remota = MockFuenteRemota();
    cache = MockCacheCatalogo();
    repositorio = CatalogoRepositorioImpl(remota, cache, esperar: esperaInstantanea);
  });

  group('catalogo', () {
    test('devuelve la página del servidor y sincroniza la copia local si cabe en una página', () async {
      final pagina = paginaPrueba();
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => Exito(pagina));

      final r = await repositorio.catalogo(filtro, 1);

      expect(r.datosONull, pagina);
      verify(cache.reemplazarProductos(filtro, pagina.items)).called(1);
    });

    test('con varias páginas solo agrega a la copia local (no reemplaza)', () async {
      final pagina = paginaPrueba(totalPaginas: 3);
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => Exito(pagina));

      await repositorio.catalogo(filtro, 1);

      verify(cache.guardarProductos(pagina.items)).called(1);
      verifyNever(cache.reemplazarProductos(filtro, pagina.items));
    });

    test('sin conexión usa la copia local y marca el origen como caché', () async {
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => sinConexion);
      when(cache.productos(filtro)).thenAnswer((_) async => [productoPrueba()]);

      final r = await repositorio.catalogo(filtro, 1);

      final datos = r.datosONull!;
      expect(datos.origen, Origen.cache);
      expect(datos.items, hasLength(1));
      expect(datos.hayMas, isFalse);
    });

    test('la copia local ignora productos agotados', () async {
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => sinConexion);
      when(cache.productos(filtro)).thenAnswer((_) async => [productoPrueba(stock: 0)]);

      final r = await repositorio.catalogo(filtro, 1);

      expect(r, isA<Fallo<PaginaProductos>>());
    });

    test('sin conexión y sin copia local devuelve el error', () async {
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => sinConexion);

      final r = await repositorio.catalogo(filtro, 1);

      expect(r.errorONull, isA<ErrorSinConexion>());
    });

    test('reintenta 3 veces los errores de red antes de rendirse', () async {
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => sinConexion);

      await repositorio.catalogo(filtro, 1);

      verify(remota.catalogo(filtro, 1, 20)).called(3);
    });

    test('se recupera si un reintento tiene éxito', () async {
      final pagina = paginaPrueba();
      var llamadas = 0;
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async {
        llamadas++;
        return llamadas < 2 ? sinConexion : Exito(pagina);
      });

      final r = await repositorio.catalogo(filtro, 1);

      expect(r.datosONull, pagina);
      expect(llamadas, 2);
    });

    test('un error HTTP no se reintenta ni usa la copia local', () async {
      const error = ErrorHttp(status: 400, codigo: 'BAD', mensaje: 'Filtro inválido');
      when(remota.catalogo(filtro, 1, 20)).thenAnswer((_) async => const Fallo<PaginaProductos>(error));

      final r = await repositorio.catalogo(filtro, 1);

      expect(r.errorONull, error);
      verify(remota.catalogo(filtro, 1, 20)).called(1);
      verifyNever(cache.productos(filtro));
    });

    test('un fallo en la página 2 no reemplaza lo ya cargado con la copia local', () async {
      when(remota.catalogo(filtro, 2, 20)).thenAnswer((_) async => sinConexion);

      final r = await repositorio.catalogo(filtro, 2);

      expect(r, isA<Fallo<PaginaProductos>>());
      verifyNever(cache.productos(filtro));
    });
  });

  group('producto', () {
    test('guarda el producto recibido', () async {
      final p = productoPrueba();
      when(remota.producto(1)).thenAnswer((_) async => Exito(p));

      final r = await repositorio.producto(1);

      expect(r.datosONull!.datos, p);
      expect(r.datosONull!.desdeCache, isFalse);
      verify(cache.guardarProductos([p])).called(1);
    });

    test('sin conexión devuelve el producto guardado', () async {
      final p = productoPrueba();
      when(remota.producto(1)).thenAnswer((_) async => const Fallo<Producto>(ErrorSinConexion()));
      when(cache.producto(1)).thenAnswer((_) async => p);

      final r = await repositorio.producto(1);

      expect(r.datosONull!.desdeCache, isTrue);
    });

    test('si el servidor responde 404 borra el producto de la copia local', () async {
      when(remota.producto(1)).thenAnswer((_) async =>
          const Fallo<Producto>(ErrorHttp(status: 404, codigo: 'NOT_FOUND', mensaje: 'No existe')));

      final r = await repositorio.producto(1);

      expect(r, isA<Fallo<ConOrigen<Producto>>>());
      verify(cache.eliminarProducto(1)).called(1);
    });
  });

  group('locales', () {
    test('guarda los locales y los devuelve con origen red', () async {
      final locales = [localPrueba()];
      when(remota.locales()).thenAnswer((_) async => Exito(locales));

      final r = await repositorio.locales();

      expect(r.datosONull!.desdeCache, isFalse);
      verify(cache.guardarLocales(locales)).called(1);
    });

    test('sin conexión usa los locales guardados', () async {
      when(remota.locales()).thenAnswer((_) async => const Fallo<List<Local>>(ErrorSinConexion()));
      when(cache.locales()).thenAnswer((_) async => [localPrueba()]);

      final r = await repositorio.locales();

      expect(r.datosONull!.desdeCache, isTrue);
      expect(r.datosONull!.datos, hasLength(1));
    });
  });
}
