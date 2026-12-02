import 'package:equatable/equatable.dart';

import '../../domain/catalogo/catalogos.dart';
import '../../domain/comercio/producto_entrada.dart';
import '../../domain/pedidos/pedido_entrada.dart';
import '../../domain/pedidos/tipo_entrega.dart';

/// Formulario del comercio tal como lo escribe el usuario (texto sin convertir).
class FormularioProducto extends Equatable {
  const FormularioProducto({
    this.nombre = '',
    this.descripcion = '',
    this.categoria = '',
    this.dieta = '',
    this.precioOriginal = '',
    this.precioFinal = '',
    this.stock = '',
    this.peso = '',
  });

  final String nombre;
  final String descripcion;
  final String categoria;
  final String dieta;
  final String precioOriginal;
  final String precioFinal;
  final String stock;
  final String peso;

  FormularioProducto copyWith({
    String? nombre,
    String? descripcion,
    String? categoria,
    String? dieta,
    String? precioOriginal,
    String? precioFinal,
    String? stock,
    String? peso,
  }) =>
      FormularioProducto(
        nombre: nombre ?? this.nombre,
        descripcion: descripcion ?? this.descripcion,
        categoria: categoria ?? this.categoria,
        dieta: dieta ?? this.dieta,
        precioOriginal: precioOriginal ?? this.precioOriginal,
        precioFinal: precioFinal ?? this.precioFinal,
        stock: stock ?? this.stock,
        peso: peso ?? this.peso,
      );

  @override
  List<Object?> get props =>
      [nombre, descripcion, categoria, dieta, precioOriginal, precioFinal, stock, peso];
}

/// Resultado de validar: valor listo para enviar o errores por campo.
class Validacion<T> {
  const Validacion(this.valor, this.errores);

  final T? valor;
  final Map<String, String> errores;

  bool get esValido => valor != null && errores.isEmpty;
}

/// Reglas de negocio y validaciones del cliente. Son las mismas que aplica el servidor,
/// para avisar al usuario antes de enviar; el servidor siempre tiene la última palabra.
class Reglas {
  Reglas._();

  static const int descuentoMinimo = 40;
  static const int cantidadMaxima = 10;

  /// Porcentaje de descuento redondeado hacia abajo (igual que el servidor).
  static int descuento(int originalCentimos, int finalCentimos) =>
      originalCentimos <= 0 ? 0 : ((originalCentimos - finalCentimos) * 100) ~/ originalCentimos;

  /// Convierte "11.50" o "11,50" a céntimos. Devuelve null si no es un importe válido.
  static int? centimos(String texto) {
    final t = texto.trim().replaceAll(',', '.');
    final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
    if (m == null) return null;
    final enteros = int.tryParse(m.group(1)!);
    if (enteros == null) return null;
    final decimales = (m.group(2) ?? '').padRight(2, '0');
    return enteros * 100 + int.parse(decimales);
  }

  static String soles(int centimos) => 'S/ ${(centimos / 100).toStringAsFixed(2)}';

  static Validacion<ProductoEntrada> validarProducto(FormularioProducto f, {required bool esCreacion}) {
    final e = <String, String>{};
    final nombre = f.nombre.trim();
    if (nombre.length < 3) {
      e['nombre'] = 'Escribe al menos 3 caracteres.';
    } else if (nombre.length > 80) {
      e['nombre'] = 'Máximo 80 caracteres.';
    }
    if (f.descripcion.trim().length > 280) e['descripcion'] = 'Máximo 280 caracteres.';
    if (!Catalogos.categorias.contains(f.categoria)) e['categoria'] = 'Selecciona una categoría.';
    if (!Catalogos.dietas.contains(f.dieta)) e['dieta'] = 'Selecciona el tipo de alimentación.';

    final original = centimos(f.precioOriginal);
    final finalC = centimos(f.precioFinal);
    if (original == null) {
      e['precioOriginal'] = 'Ingresa un importe válido, por ejemplo 20.00.';
    } else if (original < 100) {
      e['precioOriginal'] = 'El precio original mínimo es S/ 1.00.';
    } else if (original > 100000) {
      e['precioOriginal'] = 'El precio original máximo es S/ 1000.00.';
    }
    if (finalC == null) {
      e['precioFinal'] = 'Ingresa un importe válido, por ejemplo 11.00.';
    } else if (finalC < 50) {
      e['precioFinal'] = 'El precio final mínimo es S/ 0.50.';
    } else if (original != null && finalC >= original) {
      e['precioFinal'] = 'Debe ser menor que el precio original.';
    } else if (original != null && descuento(original, finalC) < descuentoMinimo) {
      e['precioFinal'] =
          'El descuento es ${descuento(original, finalC)} %. El mínimo es $descuentoMinimo %.';
    }

    final stock = int.tryParse(f.stock.trim());
    final stockMinimo = esCreacion ? 1 : 0;
    if (stock == null || stock < stockMinimo || stock > 999) {
      e['stock'] = esCreacion ? 'Ingresa un stock entre 1 y 999.' : 'Ingresa un stock entre 0 y 999.';
    }
    final peso = int.tryParse(f.peso.trim());
    if (peso == null || peso < 1 || peso > 20000) e['peso'] = 'Ingresa un peso entre 1 y 20000 g.';

    if (e.isNotEmpty) return Validacion<ProductoEntrada>(null, e);
    return Validacion<ProductoEntrada>(
      ProductoEntrada(
        nombre: nombre,
        descripcion: f.descripcion.trim(),
        categoria: f.categoria,
        dieta: f.dieta,
        precioOriginalCentimos: original!,
        precioFinalCentimos: finalC!,
        stock: stock!,
        pesoGramos: peso!,
      ),
      const {},
    );
  }

  /// Valida un pedido. [stockDisponible] son las unidades que el usuario puede tomar:
  /// al crear, el stock del producto; al editar, el stock más lo ya reservado.
  static Validacion<PedidoEntrada> validarPedido({
    required int cantidad,
    required TipoEntrega tipoEntrega,
    required String direccion,
    required String comentario,
    required int stockDisponible,
  }) {
    final e = <String, String>{};
    final maximo = stockDisponible < cantidadMaxima ? stockDisponible : cantidadMaxima;
    if (maximo < 1) {
      e['cantidad'] = 'No hay unidades disponibles.';
    } else if (cantidad < 1 || cantidad > maximo) {
      e['cantidad'] = 'Elige entre 1 y $maximo unidades.';
    }
    final dir = direccion.trim();
    if (tipoEntrega == TipoEntrega.delivery) {
      if (dir.length < 5) {
        e['direccion'] = 'Escribe la dirección de entrega.';
      } else if (dir.length > 150) {
        e['direccion'] = 'Máximo 150 caracteres.';
      }
    }
    if (comentario.trim().length > 200) e['comentario'] = 'Máximo 200 caracteres.';
    if (e.isNotEmpty) return Validacion<PedidoEntrada>(null, e);
    return Validacion<PedidoEntrada>(
      PedidoEntrada(
        cantidad: cantidad,
        tipoEntrega: tipoEntrega,
        direccionEntrega: tipoEntrega == TipoEntrega.delivery ? dir : null,
        comentario: comentario.trim(),
      ),
      const {},
    );
  }

  /// Traduce los nombres de campo del servidor a los del formulario.
  static Map<String, String> camposServidorAFormulario(Map<String, String> campos) =>
      campos.map((k, v) {
        final clave = switch (k) {
          'precioOriginalCentimos' => 'precioOriginal',
          'precioFinalCentimos' => 'precioFinal',
          'pesoGramos' => 'peso',
          'direccionEntrega' => 'direccion',
          _ => k,
        };
        return MapEntry(clave, v);
      });
}
