import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/repository/pedidos_repositorio_impl.dart';
import 'package:huella_t3/domain/pedidos/pedido.dart';
import 'package:huella_t3/domain/pedidos/pedido_entrada.dart';
import 'package:huella_t3/domain/pedidos/tipo_entrega.dart';
import 'package:mockito/mockito.dart';

import '../helpers/datos_prueba.dart';
import '../helpers/mocks.dart';

void main() {
  late MockFuenteRemota remota;
  late MockCachePedidos cache;
  late PedidosRepositorioImpl repositorio;

  const entrada = PedidoEntrada(
    cantidad: 2,
    tipoEntrega: TipoEntrega.recojo,
    direccionEntrega: null,
    comentario: '',
  );
  const sinConexion = ErrorSinConexion();

  setUp(() {
    remota = MockFuenteRemota();
    cache = MockCachePedidos();
    repositorio = PedidosRepositorioImpl(remota, cache, esperar: esperaInstantanea);
  });

  test('pedidos expone la copia local', () {
    final lista = [pedidoPrueba()];
    when(cache.observar()).thenAnswer((_) => Stream.value(lista));

    expect(repositorio.pedidos, emits(lista));
  });

  group('refrescar', () {
    test('reemplaza la copia local con los pedidos del servidor', () async {
      final lista = [pedidoPrueba(), pedidoPrueba(id: 101)];
      when(remota.pedidos()).thenAnswer((_) async => Exito(lista));

      final r = await repositorio.refrescar();

      expect(r, isA<Exito<void>>());
      verify(cache.reemplazarTodos(lista)).called(1);
    });

    test('sin conexión conserva la copia y devuelve el error tras 3 intentos', () async {
      when(remota.pedidos()).thenAnswer((_) async => const Fallo<List<Pedido>>(sinConexion));

      final r = await repositorio.refrescar();

      expect(r.errorONull, sinConexion);
      verify(remota.pedidos()).called(3);
      verifyNever(cache.reemplazarTodos(any));
    });
  });

  group('crear', () {
    test('guarda el pedido creado en la copia local', () async {
      final pedido = pedidoPrueba();
      when(remota.crearPedido(1, entrada)).thenAnswer((_) async => Exito(pedido));

      final r = await repositorio.crear(1, entrada);

      expect(r.datosONull, pedido);
      verify(cache.guardar(pedido)).called(1);
    });

    test('no reintenta: una reserva duplicada sería peor que un error', () async {
      when(remota.crearPedido(1, entrada)).thenAnswer((_) async => const Fallo<Pedido>(sinConexion));

      final r = await repositorio.crear(1, entrada);

      expect(r.errorONull, sinConexion);
      verify(remota.crearPedido(1, entrada)).called(1);
      verifyNever(cache.guardar(any));
    });

    test('propaga el error del servidor (stock agotado)', () async {
      const agotado = ErrorHttp(status: 409, codigo: 'STOCK', mensaje: 'Stock insuficiente');
      when(remota.crearPedido(1, entrada)).thenAnswer((_) async => const Fallo<Pedido>(agotado));

      final r = await repositorio.crear(1, entrada);

      expect(r.errorONull, agotado);
    });
  });

  group('actualizar', () {
    test('guarda el pedido actualizado', () async {
      final pedido = pedidoPrueba(cantidad: 3);
      when(remota.actualizarPedido(100, entrada)).thenAnswer((_) async => Exito(pedido));

      await repositorio.actualizar(100, entrada);

      verify(cache.guardar(pedido)).called(1);
    });
  });

  group('cancelar', () {
    test('marca el pedido como cancelado en la copia local', () async {
      when(remota.cancelarPedido(100)).thenAnswer((_) async => const Exito<void>(null));

      final r = await repositorio.cancelar(100);

      expect(r, isA<Exito<void>>());
      verify(cache.marcarCancelado(100)).called(1);
    });

    test('si el servidor falla no toca la copia local', () async {
      when(remota.cancelarPedido(100)).thenAnswer((_) async => const Fallo<void>(sinConexion));

      await repositorio.cancelar(100);

      verifyNever(cache.marcarCancelado(100));
    });
  });
}
