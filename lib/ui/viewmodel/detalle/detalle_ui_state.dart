import '../../../domain/catalogo/producto.dart';
import '../../state/aviso.dart';
import '../../state/ui_state.dart';
import '../pedidos/formulario_pedido.dart';

class DetalleUiState {
  const DetalleUiState({
    this.producto = const UiCargando<Producto>(),
    this.esFavorito = false,
    this.formulario = const FormularioPedido(),
    this.enviando = false,
    this.fotoUrl,
  });

  final UiState<Producto> producto;
  final bool esFavorito;
  final FormularioPedido formulario;
  final bool enviando;

  /// Foto del producto en Firebase Storage; null = foto de referencia de la app.
  final String? fotoUrl;

  DetalleUiState copyWith({
    UiState<Producto>? producto,
    bool? esFavorito,
    FormularioPedido? formulario,
    bool? enviando,
    Object? fotoUrl = sinCambio,
  }) =>
      DetalleUiState(
        producto: producto ?? this.producto,
        esFavorito: esFavorito ?? this.esFavorito,
        formulario: formulario ?? this.formulario,
        enviando: enviando ?? this.enviando,
        fotoUrl: identical(fotoUrl, sinCambio) ? this.fotoUrl : fotoUrl as String?,
      );
}
