
import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/repository/con_origen.dart';
import 'package:huella_t3/domain/catalogo/producto.dart';
import 'package:huella_t3/domain/origen.dart';
import 'package:huella_t3/domain/pedidos/pedido.dart';
import 'package:huella_t3/domain/pedidos/pedido_entrada.dart';
import 'package:huella_t3/domain/pedidos/tipo_entrega.dart';
import 'package:huella_t3/ui/state/aviso.dart';
import 'package:huella_t3/ui/state/ui_state.dart';
import 'package:huella_t3/ui/viewmodel/detalle/detalle_view_model.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockCatalogoRepositorio catalogo;
  late MockPedidosRepositorio pedidos;
  late MockFavoritosRepositorio favoritos;
  late MockFotosRepositorio fotos;

  Resultado<ConOrigen<Producto>> producto({int stock = 5}) =>
      Exito(ConOrigen(productoPrueba(stock: stock), Origen.red));

  DetalleViewModel crear() => DetalleViewModel(1, catalogo, pedidos, favoritos, fotos);

  setUp(() {
    catalogo = MockCatalogoRepositorio();
    pedidos = MockPedidosRepositorio();
    favoritos = MockFavoritosRepositorio();
    fotos = MockFotosRepositorio();
    when(favoritos.favoritos).thenAnswer((_) => Stream.value(<int>{10}));
    when(catalogo.producto(1)).thenAnswer((_) async => producto());
  });

  test('carga el producto y refleja si su comercio es favorito', () async {
    final vm = crear();
    expect(vm.estado.producto, isA<UiCargando<Producto>>());

    await pumpEventQueue();

    expect((vm.estado.producto as UiExito<Producto>).datos.id, 1);
    expect(vm.estado.esFavorito, isTrue); // El comercio del producto es el 10.
    vm.dispose();
  });

  test('un error de carga se muestra como estado de error', () async {
    when(catalogo.producto(1))
        .thenAnswer((_) async => const Fallo<ConOrigen<Producto>>(ErrorSinConexion()));

    final vm = crear();
    await pumpEventQueue();

    expect(vm.estado.producto, isA<UiError<Producto>>());
    vm.dispose();
  });

  test('si el stock baja de la cantidad elegida, la cantidad se ajusta', () async {
    final vm = crear();
    await pumpEventQueue();
    vm.cambiarCantidad(5);

    when(catalogo.producto(1)).thenAnswer((_) async => producto(stock: 2));
    await vm.reintentar();

    expect(vm.estado.formulario.cantidad, 2);
    vm.dispose();
  });

  group('reservar', () {
    test('delivery sin dirección no llama al servidor y marca el campo', () async {
      final vm = crear();
      await pumpEventQueue();
      vm.cambiarTipoEntrega(TipoEntrega.delivery);

      await vm.reservar();

      expect(vm.estado.formulario.errores['direccion'], isNotNull);
      verifyNever(pedidos.crear(1, any));
      vm.dispose();
    });

    test('editar el campo con error limpia el error', () async {
      final vm = crear();
      await pumpEventQueue();
      vm.cambiarTipoEntrega(TipoEntrega.delivery);
      await vm.reservar();

      vm.cambiarDireccion('Jr. Junín 456');

      expect(vm.estado.formulario.errores.containsKey('direccion'), isFalse);
      vm.dispose();
    });

    test('éxito: crea el pedido, avisa y emite pedidoCreado', () async {
      final pedido = pedidoPrueba();
      const entrada = PedidoEntrada(
        cantidad: 2,
        tipoEntrega: TipoEntrega.recojo,
        direccionEntrega: null,
        comentario: '',
      );
      when(pedidos.crear(1, entrada)).thenAnswer((_) async => Exito(pedido));

      final vm = crear();
      await pumpEventQueue();
      final creados = <int>[];
      final avisos = <Aviso>[];
      vm.pedidoCreado.listen(creados.add);
      vm.avisos.listen(avisos.add);
      vm.cambiarCantidad(2);

      await vm.reservar();
      await pumpEventQueue();

      expect(creados, [pedido.id]);
      expect(avisos.single.esError, isFalse);
      expect(avisos.single.texto, contains('S/ 20.00'));
      expect(vm.estado.enviando, isFalse);
      expect(vm.estado.formulario.cantidad, 1); // El formulario vuelve a su estado inicial.
      vm.dispose();
    });

    test('stock agotado (409): avisa del error y vuelve a consultar el producto', () async {
      const entrada = PedidoEntrada(
        cantidad: 1,
        tipoEntrega: TipoEntrega.recojo,
        direccionEntrega: null,
        comentario: '',
      );
      when(pedidos.crear(1, entrada)).thenAnswer((_) async => const Fallo<Pedido>(
          ErrorHttp(status: 409, codigo: 'STOCK_INSUFICIENTE', mensaje: 'Ya no hay stock suficiente')));

      final vm = crear();
      await pumpEventQueue();
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);

      await vm.reservar();
      await pumpEventQueue();

      expect(avisos.single.esError, isTrue);
      expect(avisos.single.texto, 'Ya no hay stock suficiente');
      verify(catalogo.producto(1)).called(2); // Carga inicial + refresco tras el conflicto.
      vm.dispose();
    });

    test('errores por campo del servidor se muestran en el formulario', () async {
      const entrada = PedidoEntrada(
        cantidad: 1,
        tipoEntrega: TipoEntrega.recojo,
        direccionEntrega: null,
        comentario: '',
      );
      when(pedidos.crear(1, entrada)).thenAnswer((_) async => const Fallo<Pedido>(ErrorHttp(
          status: 400,
          codigo: 'VALIDACION',
          mensaje: 'Datos inválidos',
          campos: {'direccionEntrega': 'Dirección no válida'})));

      final vm = crear();
      await pumpEventQueue();
      await vm.reservar();

      expect(vm.estado.formulario.errores['direccion'], 'Dirección no válida');
      vm.dispose();
    });
  });

  group('favorito', () {
    test('sin conexión avisa que el cambio queda pendiente', () async {
      when(favoritos.alternar(10)).thenAnswer((_) async => const Exito<bool>(false));

      final vm = crear();
      await pumpEventQueue();
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);

      await vm.alternarFavorito();
      await pumpEventQueue();

      expect(avisos.single.texto, contains('Sin conexión'));
      vm.dispose();
    });

    test('si el servidor lo rechaza muestra el error', () async {
      when(favoritos.alternar(10)).thenAnswer((_) async => const Fallo<bool>(
          ErrorHttp(status: 404, codigo: 'NOT_FOUND', mensaje: 'El comercio ya no existe')));

      final vm = crear();
      await pumpEventQueue();
      final avisos = <Aviso>[];
      vm.avisos.listen(avisos.add);

      await vm.alternarFavorito();
      await pumpEventQueue();

      expect(avisos.single.esError, isTrue);
      vm.dispose();
    });
  });
}
