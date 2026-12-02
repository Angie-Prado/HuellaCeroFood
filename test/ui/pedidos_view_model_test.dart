import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/repository/con_origen.dart';
import 'package:huella_t3/domain/origen.dart';
import 'package:huella_t3/domain/pedidos/estado_pedido.dart';
import 'package:huella_t3/domain/pedidos/pedido.dart';
import 'package:huella_t3/domain/pedidos/pedido_entrada.dart';
import 'package:huella_t3/domain/pedidos/tipo_entrega.dart';
import 'package:huella_t3/ui/state/aviso.dart';
import 'package:huella_t3/ui/state/ui_state.dart';
import 'package:huella_t3/ui/viewmodel/pedidos/pedidos_view_model.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockPedidosRepositorio repositorio;
  late MockCatalogoRepositorio catalogo;
  late StreamController<List<Pedido>> flujo;

  setUp(() {
    repositorio = MockPedidosRepositorio();
    catalogo = MockCatalogoRepositorio();
    flujo = StreamController<List<Pedido>>();
    when(repositorio.pedidos).thenAnswer((_) => flujo.stream);
    when(repositorio.refrescar()).thenAnswer((_) async => const Exito<void>(null));
    when(catalogo.producto(1))
        .thenAnswer((_) async => Exito(ConOrigen(productoPrueba(stock: 5), Origen.red)));
  });

  tearDown(() => flujo.close());

  Future<PedidosViewModel> crearConPedidos(List<Pedido> lista) async {
    final vm = PedidosViewModel(repositorio, catalogo);
    flujo.add(lista);
    await pumpEventQueue();
    return vm;
  }

  group('lista', () {
    test('muestra los pedidos que emite la copia local', () async {
      final vm = await crearConPedidos([pedidoPrueba(), pedidoPrueba(id: 101)]);

      final lista = (vm.estado.lista as UiExito<List<Pedido>>).datos;
      expect(lista.map((p) => p.id), [100, 101]);
      vm.dispose();
    });

    test('sin pedidos muestra el estado vacío', () async {
      final vm = await crearConPedidos([]);

      expect(vm.estado.lista, isA<UiVacio<List<Pedido>>>());
      vm.dispose();
    });

    test('si no hay copia local y falla el refresco, muestra el error', () async {
      when(repositorio.refrescar())
          .thenAnswer((_) async => const Fallo<void>(ErrorSinConexion()));

      final vm = PedidosViewModel(repositorio, catalogo);
      await pumpEventQueue();

      expect(vm.estado.lista, isA<UiError<List<Pedido>>>());
      expect(vm.estado.refrescando, isFalse);
      vm.dispose();
    });

    test('si ya hay datos y falla el refresco, los conserva y avisa', () async {
      final vm = await crearConPedidos([pedidoPrueba()]);
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);
      when(repositorio.refrescar()).thenAnswer((_) async => const Fallo<void>(ErrorSinConexion()));

      await vm.refrescar();
      await pumpEventQueue();

      expect(vm.estado.lista, isA<UiExito<List<Pedido>>>());
      expect(avisos.single.esError, isTrue);
      vm.dispose();
    });
  });

  group('edición', () {
    test('solo se pueden editar pedidos reservados', () async {
      final vm = await crearConPedidos([pedidoPrueba(estado: EstadoPedido.completado)]);

      await vm.abrirEdicion(pedidoPrueba(estado: EstadoPedido.completado));

      expect(vm.estado.edicion, isNull);
      vm.dispose();
    });

    test('al abrir calcula el stock disponible: stock actual + lo ya reservado', () async {
      final vm = await crearConPedidos([pedidoPrueba()]);

      await vm.abrirEdicion(pedidoPrueba(cantidad: 2));

      expect(vm.estado.edicion!.stockDisponible, 7);
      expect(vm.estado.edicion!.formulario.cantidad, 2);
      vm.dispose();
    });

    test('una cantidad mayor al stock disponible no llega al servidor', () async {
      final vm = await crearConPedidos([pedidoPrueba()]);
      await vm.abrirEdicion(pedidoPrueba(cantidad: 2));
      vm.cambiarCantidad(9); // Máximo permitido: 7.

      final guardado = await vm.guardarEdicion();

      expect(guardado, isFalse);
      expect(vm.estado.edicion!.formulario.errores['cantidad'], isNotNull);
      verifyNever(repositorio.actualizar(100, any));
      vm.dispose();
    });

    test('guardar con datos válidos actualiza, cierra la edición y avisa', () async {
      const entrada = PedidoEntrada(
        cantidad: 3,
        tipoEntrega: TipoEntrega.recojo,
        direccionEntrega: null,
        comentario: '',
      );
      when(repositorio.actualizar(100, entrada))
          .thenAnswer((_) async => Exito(pedidoPrueba(cantidad: 3)));
      final vm = await crearConPedidos([pedidoPrueba()]);
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);
      await vm.abrirEdicion(pedidoPrueba(cantidad: 2));
      vm.cambiarCantidad(3);

      final guardado = await vm.guardarEdicion();
      await pumpEventQueue();

      expect(guardado, isTrue);
      expect(vm.estado.edicion, isNull);
      expect(avisos.single.texto, 'Pedido actualizado.');
      vm.dispose();
    });

    test('si el servidor falla, la edición sigue abierta con el error', () async {
      when(repositorio.actualizar(100, any)).thenAnswer((_) async => const Fallo<Pedido>(
          ErrorHttp(status: 409, codigo: 'ESTADO', mensaje: 'El pedido ya no se puede modificar')));
      final vm = await crearConPedidos([pedidoPrueba()]);
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);
      await vm.abrirEdicion(pedidoPrueba(cantidad: 2));

      final guardado = await vm.guardarEdicion();
      await pumpEventQueue();

      expect(guardado, isFalse);
      expect(vm.estado.edicion, isNotNull);
      expect(vm.estado.edicion!.guardando, isFalse);
      expect(avisos.single.texto, 'El pedido ya no se puede modificar');
      vm.dispose();
    });
  });

  group('cancelar', () {
    test('éxito: avisa que las unidades volvieron al stock', () async {
      when(repositorio.cancelar(100)).thenAnswer((_) async => const Exito<void>(null));
      final vm = await crearConPedidos([pedidoPrueba()]);
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);

      await vm.cancelar(pedidoPrueba());
      await pumpEventQueue();

      expect(avisos.single.texto, contains('stock'));
      expect(vm.estado.cancelandoId, isNull);
      vm.dispose();
    });

    test('fallo: avisa del error y libera el botón', () async {
      when(repositorio.cancelar(100)).thenAnswer((_) async => const Fallo<void>(ErrorSinConexion()));
      final vm = await crearConPedidos([pedidoPrueba()]);
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);

      await vm.cancelar(pedidoPrueba());
      await pumpEventQueue();

      expect(avisos.single.esError, isTrue);
      expect(vm.estado.cancelandoId, isNull);
      vm.dispose();
    });
  });
}
