import '../../../core/reglas/reglas.dart';
import '../../../domain/catalogo/local.dart';
import '../../../domain/catalogo/producto.dart';
import '../../state/aviso.dart';
import '../../state/ui_state.dart';

/// Formulario de alta/edición de producto, incluida la foto elegida en la galería.
class EdicionProducto {
  const EdicionProducto({
    this.producto,
    this.formulario = const FormularioProducto(),
    this.errores = const {},
    this.rutaFoto,
    this.fotoActualUrl,
    this.quitarFoto = false,
    this.guardando = false,
  });

  /// Producto que se edita; null = alta.
  final Producto? producto;
  final FormularioProducto formulario;
  final Map<String, String> errores;

  /// Archivo local elegido con image_picker, pendiente de subir a Firebase Storage.
  final String? rutaFoto;

  /// Foto ya publicada (Storage), si existe.
  final String? fotoActualUrl;
  final bool quitarFoto;
  final bool guardando;

  bool get esCreacion => producto == null;

  EdicionProducto copyWith({
    FormularioProducto? formulario,
    Map<String, String>? errores,
    Object? rutaFoto = sinCambio,
    bool? quitarFoto,
    bool? guardando,
  }) =>
      EdicionProducto(
        producto: producto,
        formulario: formulario ?? this.formulario,
        errores: errores ?? this.errores,
        rutaFoto: identical(rutaFoto, sinCambio) ? this.rutaFoto : rutaFoto as String?,
        fotoActualUrl: fotoActualUrl,
        quitarFoto: quitarFoto ?? this.quitarFoto,
        guardando: guardando ?? this.guardando,
      );
}

class ComercioUiState {
  const ComercioUiState({
    this.locales = const UiCargando<List<Local>>(),
    this.localId,
    this.productos = const UiCargando<List<Producto>>(),
    this.edicion,
    this.retirandoId,
    this.fotos = const {},
  });

  final UiState<List<Local>> locales;
  final int? localId;
  final UiState<List<Producto>> productos;
  final EdicionProducto? edicion;
  final int? retirandoId;
  final Map<int, String> fotos;

  Local? get local {
    final c = locales;
    if (c is! UiExito<List<Local>>) return null;
    for (final l in c.datos) {
      if (l.id == localId) return l;
    }
    return null;
  }

  ComercioUiState copyWith({
    UiState<List<Local>>? locales,
    Object? localId = sinCambio,
    UiState<List<Producto>>? productos,
    Object? edicion = sinCambio,
    Object? retirandoId = sinCambio,
    Map<int, String>? fotos,
  }) =>
      ComercioUiState(
        locales: locales ?? this.locales,
        localId: identical(localId, sinCambio) ? this.localId : localId as int?,
        productos: productos ?? this.productos,
        edicion: identical(edicion, sinCambio) ? this.edicion : edicion as EdicionProducto?,
        retirandoId: identical(retirandoId, sinCambio) ? this.retirandoId : retirandoId as int?,
        fotos: fotos ?? this.fotos,
      );
}
