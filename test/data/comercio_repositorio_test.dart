import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/repository/comercio_repositorio_impl.dart';
import 'package:huella_t3/domain/catalogo/producto.dart';
import 'package:huella_t3/domain/comercio/producto_entrada.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockFuenteRemota remota;
  late MockCacheCatalogo cache;
  late ComercioRepositorioImpl repositorio;

  const entrada = ProductoEntrada(
    nombre: 'Pan del día',
    descripcion: '',
    categoria: 'Panadería',
    dieta: 'Vegano',
    precioOriginalCentimos: 2000,
    precioFinalCentimos: 1000,
    stock: 5,
    pesoGramos: 300,
  );
  const sinConexion = ErrorSinConexion();

  setUp(() {
    remota = MockFuenteRemota();
    cache = MockCacheCatalogo();
    repositorio = ComercioRepositorioImpl(remota, cache, esperar: esperaInstantanea);
  });

  group('productos', () {
    test('devuelve los del servidor y reemplaza la copia del local', () async {
      final lista = [productoPrueba(), productoPrueba(id: 2)];
      when(remota.productosDeLocal(10)).thenAnswer((_) async => Exito(lista));

      final r = await repositorio.productos(10);

      expect(r.datosONull!.datos, lista);
      expect(r.datosONull!.desdeCache, isFalse);
      verify(cache.reemplazarProductosDeLocal(10, lista)).called(1);
    });

    test('sin conexión muestra la última copia guardada', () async {
      when(remota.productosDeLocal(10)).thenAnswer((_) async => const Fallo<List<Producto>>(sinConexion));
      when(cache.productosDeLocal(10)).thenAnswer((_) async => [productoPrueba()]);

      final r = await repositorio.productos(10);

      expect(r.datosONull!.desdeCache, isTrue);
      expect(r.datosONull!.datos, hasLength(1));
    });

    test('un error HTTP no cae a la copia local', () async {
      const error = ErrorHttp(status: 403, codigo: 'FORBIDDEN', mensaje: 'Sin permiso');
      when(remota.productosDeLocal(10)).thenAnswer((_) async => const Fallo<List<Producto>>(error));

      final r = await repositorio.productos(10);

      expect(r.errorONull, error);
    });
  });

  group('crear / actualizar', () {
    test('crear guarda el producto en la copia local', () async {
      final p = productoPrueba();
      when(remota.crearProducto(10, entrada)).thenAnswer((_) async => Exito(p));

      final r = await repositorio.crear(10, entrada);

      expect(r.datosONull, p);
      verify(cache.guardarProductos([p])).called(1);
    });

    test('crear no reintenta ni guarda si falla', () async {
      when(remota.crearProducto(10, entrada)).thenAnswer((_) async => const Fallo<Producto>(sinConexion));

      final r = await repositorio.crear(10, entrada);

      expect(r.errorONull, sinConexion);
      verify(remota.crearProducto(10, entrada)).called(1);
      verifyNever(cache.guardarProductos(any));
    });

    test('actualizar guarda el producto modificado', () async {
      final p = productoPrueba(stock: 2);
      when(remota.actualizarProducto(10, 1, entrada)).thenAnswer((_) async => Exito(p));

      await repositorio.actualizar(10, 1, entrada);

      verify(cache.guardarProductos([p])).called(1);
    });
  });

  group('eliminar', () {
    test('borra el producto de la copia local', () async {
      when(remota.eliminarProducto(10, 1)).thenAnswer((_) async => const Exito<void>(null));

      await repositorio.eliminar(10, 1);

      verify(cache.eliminarProducto(1)).called(1);
    });

    test('si el servidor responde 404 (ya no existe) también lo borra', () async {
      when(remota.eliminarProducto(10, 1)).thenAnswer((_) async =>
          const Fallo<void>(ErrorHttp(status: 404, codigo: 'NOT_FOUND', mensaje: 'No existe')));

      await repositorio.eliminar(10, 1);

      verify(cache.eliminarProducto(1)).called(1);
    });

    test('sin conexión no borra nada', () async {
      when(remota.eliminarProducto(10, 1)).thenAnswer((_) async => const Fallo<void>(sinConexion));

      final r = await repositorio.eliminar(10, 1);

      expect(r.errorONull, sinConexion);
      verifyNever(cache.eliminarProducto(1));
    });
  });
}
