import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/domain/catalogo/filtro_catalogo.dart';
import 'package:huella_t3/domain/catalogo/pagina_productos.dart';
import 'package:huella_t3/domain/catalogo/producto.dart';
import 'package:huella_t3/domain/origen.dart';
import 'package:huella_t3/ui/state/ui_state.dart';
import 'package:huella_t3/ui/viewmodel/catalogo/catalogo_view_model.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockCatalogoRepositorio repositorio;
  late MockFotosRepositorio fotos;
  late ConectividadFalsa conectividad;

  const sinFiltro = FiltroCatalogo();

  CatalogoViewModel crear() => CatalogoViewModel(repositorio, fotos, conectividad);

  setUp(() {
    repositorio = MockCatalogoRepositorio();
    fotos = MockFotosRepositorio();
    conectividad = ConectividadFalsa();
  });

  tearDown(() => conectividad.cerrar());

  test('empieza cargando y luego muestra los productos', () async {
    when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async => Exito(paginaPrueba()));

    final vm = crear();
    expect(vm.estado.contenido, isA<UiCargando<List<Producto>>>());

    await pumpEventQueue();

    final contenido = vm.estado.contenido as UiExito<List<Producto>>;
    expect(contenido.datos, hasLength(1));
    expect(contenido.desdeCache, isFalse);
    expect(vm.estado.total, 1);
    vm.dispose();
  });

  test('una página vacía produce el estado vacío', () async {
    when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async => Exito(paginaPrueba(items: [])));

    final vm = crear();
    await pumpEventQueue();

    expect(vm.estado.contenido, isA<UiVacio<List<Producto>>>());
    vm.dispose();
  });

  test('un fallo sin copia local produce el estado de error', () async {
    when(repositorio.catalogo(sinFiltro, 1))
        .thenAnswer((_) async => const Fallo<PaginaProductos>(ErrorSinConexion()));

    final vm = crear();
    await pumpEventQueue();

    final contenido = vm.estado.contenido as UiError<List<Producto>>;
    expect(contenido.error, isA<ErrorSinConexion>());
    vm.dispose();
  });

  test('marca los datos como caché cuando vienen de la copia local', () async {
    when(repositorio.catalogo(sinFiltro, 1))
        .thenAnswer((_) async => Exito(paginaPrueba(origen: Origen.cache)));

    final vm = crear();
    await pumpEventQueue();

    expect((vm.estado.contenido as UiExito<List<Producto>>).desdeCache, isTrue);
    expect(vm.estado.hayMas, isFalse);
    vm.dispose();
  });

  test('guarda las fotos de Firebase cuando llegan', () async {
    when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async => Exito(paginaPrueba()));
    when(fotos.urlsDe(any)).thenAnswer((_) async => {1: 'https://storage/foto.jpg'});

    final vm = crear();
    await pumpEventQueue();

    expect(vm.estado.fotos, {1: 'https://storage/foto.jpg'});
    vm.dispose();
  });

  test('cambiar la categoría vuelve a consultar con el nuevo filtro', () async {
    const filtroPan = FiltroCatalogo(categoria: 'Panadería');
    when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async => Exito(paginaPrueba()));
    when(repositorio.catalogo(filtroPan, 1))
        .thenAnswer((_) async => Exito(paginaPrueba(items: [productoPrueba(id: 7, nombre: 'Baguette')])));

    final vm = crear();
    await pumpEventQueue();
    vm.seleccionarCategoria('Panadería');
    await pumpEventQueue();

    expect(vm.estado.filtro.categoria, 'Panadería');
    final datos = (vm.estado.contenido as UiExito<List<Producto>>).datos;
    expect(datos.single.nombre, 'Baguette');
    vm.dispose();
  });

  test('ignora la respuesta de una carga vieja si el usuario ya cambió el filtro', () async {
    const filtroPan = FiltroCatalogo(categoria: 'Panadería');
    final lenta = Completer<Resultado<PaginaProductos>>();
    when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) => lenta.future);
    when(repositorio.catalogo(filtroPan, 1))
        .thenAnswer((_) async => Exito(paginaPrueba(items: [productoPrueba(id: 7, nombre: 'Baguette')])));

    final vm = crear();
    vm.seleccionarCategoria('Panadería');
    await pumpEventQueue();
    // La primera consulta (sin filtro) termina tarde y no debe pisar el resultado actual.
    lenta.complete(Exito(paginaPrueba(items: [productoPrueba(id: 1, nombre: 'Antiguo')])));
    await pumpEventQueue();

    final datos = (vm.estado.contenido as UiExito<List<Producto>>).datos;
    expect(datos.single.nombre, 'Baguette');
    vm.dispose();
  });

  group('paginación', () {
    test('cargarMas agrega la página siguiente sin duplicar productos', () async {
      when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async =>
          Exito(paginaPrueba(items: [productoPrueba(id: 1), productoPrueba(id: 2)], totalPaginas: 2)));
      when(repositorio.catalogo(sinFiltro, 2)).thenAnswer((_) async => Exito(
          paginaPrueba(items: [productoPrueba(id: 2), productoPrueba(id: 3)], pagina: 2, totalPaginas: 2)));

      final vm = crear();
      await pumpEventQueue();
      expect(vm.estado.hayMas, isTrue);

      await vm.cargarMas();

      final ids = (vm.estado.contenido as UiExito<List<Producto>>).datos.map((p) => p.id);
      expect(ids, [1, 2, 3]);
      expect(vm.estado.hayMas, isFalse);
      expect(vm.estado.pagina, 2);
      vm.dispose();
    });

    test('si falla la página siguiente conserva la lista y muestra el error', () async {
      when(repositorio.catalogo(sinFiltro, 1))
          .thenAnswer((_) async => Exito(paginaPrueba(totalPaginas: 2)));
      when(repositorio.catalogo(sinFiltro, 2))
          .thenAnswer((_) async => const Fallo<PaginaProductos>(ErrorSinConexion()));

      final vm = crear();
      await pumpEventQueue();
      await vm.cargarMas();

      expect(vm.estado.contenido, isA<UiExito<List<Producto>>>());
      expect(vm.estado.errorPaginacion, isNotNull);
      expect(vm.estado.cargandoMas, isFalse);
      vm.dispose();
    });

    test('no pide más páginas si ya no hay', () async {
      when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async => Exito(paginaPrueba()));

      final vm = crear();
      await pumpEventQueue();
      await vm.cargarMas();

      verifyNever(repositorio.catalogo(sinFiltro, 2));
      vm.dispose();
    });
  });

  group('conectividad', () {
    test('al recuperar la conexión recarga si había un error', () async {
      var llamadas = 0;
      when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async {
        llamadas++;
        return llamadas == 1 ? const Fallo<PaginaProductos>(ErrorSinConexion()) : Exito(paginaPrueba());
      });

      final vm = crear();
      await pumpEventQueue();
      expect(vm.estado.contenido, isA<UiError<List<Producto>>>());

      conectividad.cambiarA(true);
      await pumpEventQueue();

      expect(vm.estado.contenido, isA<UiExito<List<Producto>>>());
      vm.dispose();
    });

    test('al recuperar la conexión no recarga si los datos ya son actuales', () async {
      when(repositorio.catalogo(sinFiltro, 1)).thenAnswer((_) async => Exito(paginaPrueba()));

      final vm = crear();
      await pumpEventQueue();
      conectividad.cambiarA(true);
      await pumpEventQueue();

      verify(repositorio.catalogo(sinFiltro, 1)).called(1);
      vm.dispose();
    });
  });
}
