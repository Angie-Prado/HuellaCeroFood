import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/reglas/reglas.dart';
import 'package:huella_t3/domain/pedidos/tipo_entrega.dart';

void main() {
  group('Reglas.centimos', () {
    test('convierte importes con punto o coma', () {
      expect(Reglas.centimos('11.50'), 1150);
      expect(Reglas.centimos('11,5'), 1150);
      expect(Reglas.centimos('20'), 2000);
    });

    test('rechaza texto inválido', () {
      expect(Reglas.centimos(''), isNull);
      expect(Reglas.centimos('abc'), isNull);
      expect(Reglas.centimos('1.234'), isNull);
      expect(Reglas.centimos('-5'), isNull);
    });
  });

  group('Reglas.descuento', () {
    test('redondea hacia abajo', () {
      expect(Reglas.descuento(2000, 1000), 50);
      expect(Reglas.descuento(1000, 601), 39);
    });

    test('es cero si el precio original no es válido', () {
      expect(Reglas.descuento(0, 0), 0);
    });
  });

  group('Reglas.validarProducto', () {
    const valido = FormularioProducto(
      nombre: 'Pan integral',
      descripcion: 'Del día',
      categoria: 'Panadería',
      dieta: 'Vegano',
      precioOriginal: '20.00',
      precioFinal: '11.00',
      stock: '5',
      peso: '300',
    );

    test('acepta un formulario correcto y convierte a céntimos', () {
      final v = Reglas.validarProducto(valido, esCreacion: true);
      expect(v.esValido, isTrue);
      expect(v.valor!.precioOriginalCentimos, 2000);
      expect(v.valor!.precioFinalCentimos, 1100);
      expect(v.valor!.stock, 5);
    });

    test('exige al menos 40 % de descuento', () {
      final v = Reglas.validarProducto(valido.copyWith(precioFinal: '13.00'), esCreacion: true);
      expect(v.esValido, isFalse);
      expect(v.errores['precioFinal'], contains('40 %'));
    });

    test('el precio final debe ser menor que el original', () {
      final v = Reglas.validarProducto(valido.copyWith(precioFinal: '20.00'), esCreacion: true);
      expect(v.errores['precioFinal'], 'Debe ser menor que el precio original.');
    });

    test('al crear el stock mínimo es 1; al editar puede ser 0', () {
      final creando = Reglas.validarProducto(valido.copyWith(stock: '0'), esCreacion: true);
      final editando = Reglas.validarProducto(valido.copyWith(stock: '0'), esCreacion: false);
      expect(creando.errores.containsKey('stock'), isTrue);
      expect(editando.esValido, isTrue);
    });

    test('reporta todos los campos vacíos a la vez', () {
      final v = Reglas.validarProducto(const FormularioProducto(), esCreacion: true);
      expect(
        v.errores.keys,
        containsAll(['nombre', 'categoria', 'dieta', 'precioOriginal', 'precioFinal', 'stock', 'peso']),
      );
    });
  });

  group('Reglas.validarPedido', () {
    test('acepta un pedido de recojo', () {
      final v = Reglas.validarPedido(
        cantidad: 2,
        tipoEntrega: TipoEntrega.recojo,
        direccion: 'ignorada',
        comentario: '',
        stockDisponible: 5,
      );
      expect(v.esValido, isTrue);
      expect(v.valor!.direccionEntrega, isNull);
    });

    test('limita la cantidad a 10 unidades aunque haya más stock', () {
      final v = Reglas.validarPedido(
        cantidad: 11,
        tipoEntrega: TipoEntrega.recojo,
        direccion: '',
        comentario: '',
        stockDisponible: 50,
      );
      expect(v.errores['cantidad'], 'Elige entre 1 y 10 unidades.');
    });

    test('limita la cantidad al stock disponible', () {
      final v = Reglas.validarPedido(
        cantidad: 4,
        tipoEntrega: TipoEntrega.recojo,
        direccion: '',
        comentario: '',
        stockDisponible: 3,
      );
      expect(v.errores['cantidad'], 'Elige entre 1 y 3 unidades.');
    });

    test('delivery exige dirección', () {
      final v = Reglas.validarPedido(
        cantidad: 1,
        tipoEntrega: TipoEntrega.delivery,
        direccion: '  ',
        comentario: '',
        stockDisponible: 3,
      );
      expect(v.errores['direccion'], isNotNull);
    });

    test('delivery con dirección válida la conserva', () {
      final v = Reglas.validarPedido(
        cantidad: 1,
        tipoEntrega: TipoEntrega.delivery,
        direccion: ' Jr. Junín 456 ',
        comentario: ' sin cebolla ',
        stockDisponible: 3,
      );
      expect(v.valor!.direccionEntrega, 'Jr. Junín 456');
      expect(v.valor!.comentario, 'sin cebolla');
    });
  });
}
