import '../../../domain/pedidos/tipo_entrega.dart';

/// Datos del formulario de pedido tal como los edita el usuario.
class FormularioPedido {
  const FormularioPedido({
    this.cantidad = 1,
    this.tipoEntrega = TipoEntrega.recojo,
    this.direccion = '',
    this.comentario = '',
    this.errores = const {},
  });

  final int cantidad;
  final TipoEntrega tipoEntrega;
  final String direccion;
  final String comentario;
  final Map<String, String> errores;

  FormularioPedido copyWith({
    int? cantidad,
    TipoEntrega? tipoEntrega,
    String? direccion,
    String? comentario,
    Map<String, String>? errores,
  }) =>
      FormularioPedido(
        cantidad: cantidad ?? this.cantidad,
        tipoEntrega: tipoEntrega ?? this.tipoEntrega,
        direccion: direccion ?? this.direccion,
        comentario: comentario ?? this.comentario,
        errores: errores ?? this.errores,
      );

  /// Copia sin el error de [campo] (al editarlo, el error deja de aplicar).
  FormularioPedido sinError(String campo) => copyWith(errores: {...errores}..remove(campo));
}
