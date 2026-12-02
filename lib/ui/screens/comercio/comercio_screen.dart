import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/reglas/reglas.dart';
import '../../../core/util/formato.dart';
import '../../../domain/catalogo/catalogos.dart';
import '../../../domain/catalogo/local.dart';
import '../../../domain/catalogo/producto.dart';
import '../../state/ui_state.dart';
import '../../theme/huella_theme.dart';
import '../../viewmodel/comercio/comercio_ui_state.dart';
import '../../viewmodel/comercio/comercio_view_model.dart';
import '../../viewmodel/ubicacion/ubicacion_view_model.dart';
import '../../widgets/components.dart';
import '../../widgets/permiso_ubicacion.dart';

/// Panel del comercio: ubicación del establecimiento y CRUD de sus productos.
class ComercioScreen extends StatelessWidget {
  const ComercioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComercioViewModel>();
    final e = vm.estado;

    return RecibirAvisos<ComercioViewModel>(
      avisos: (v) => v.avisos,
      hijo: switch (e.locales) {
        UiCargando<List<Local>>() => const LoadingState(),
        UiError<List<Local>>(:final error) => ErrorState(error: error, alReintentar: vm.cargarLocales),
        UiVacio<List<Local>>() => const EmptyState(
            titulo: 'Sin comercios',
            mensaje: 'No hay comercios registrados.',
            icono: Icons.storefront_outlined,
          ),
        UiExito<List<Local>>(:final datos, :final desdeCache) => Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                vm.nuevo();
                await _abrirFormulario(context, vm);
              },
              icon: const Icon(Icons.add),
              label: const Text('Nuevo producto'),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                const ScreenHeading('Panel del comercio', subtitulo: 'Publica y administra tus excedentes'),
                if (desdeCache) ...[const SizedBox(height: 12), const CachedDataNotice()],
                const SizedBox(height: 14),
                OptionPicker(
                  etiqueta: 'Comercio',
                  opciones: [for (final l in datos) l.nombre],
                  valor: e.local?.nombre ?? '',
                  alElegir: (nombre) => vm.seleccionarLocal(datos.firstWhere((l) => l.nombre == nombre).id),
                ),
                const SizedBox(height: 14),
                if (e.local != null) _TarjetaUbicacion(local: e.local!),
                const SizedBox(height: 18),
                const SectionHeading('Productos publicados'),
                const SizedBox(height: 10),
                ..._productos(context, vm, e),
              ],
            ),
          ),
      },
    );
  }

  List<Widget> _productos(BuildContext context, ComercioViewModel vm, ComercioUiState e) {
    return switch (e.productos) {
      UiCargando<List<Producto>>() => [const LoadingState()],
      UiError<List<Producto>>(:final error) => [SizedBox(height: 220, child: ErrorState(error: error, alReintentar: vm.cargarProductos))],
      UiVacio<List<Producto>>() => [
          const SizedBox(
            height: 200,
            child: EmptyState(
              titulo: 'Sin productos',
              mensaje: 'Toca "Nuevo producto" para publicar el primero.',
              icono: Icons.inventory_2_outlined,
            ),
          ),
        ],
      UiExito<List<Producto>>(:final datos, :final desdeCache) => [
          if (desdeCache) ...[const CachedDataNotice(), const SizedBox(height: 10)],
          for (final p in datos) ...[
            _FilaProducto(
              producto: p,
              fotoUrl: e.fotos[p.id],
              retirando: e.retirandoId == p.id,
              alEditar: () async {
                vm.editar(p);
                await _abrirFormulario(context, vm);
              },
              alRetirar: () async {
                final ok = await confirmar(
                  context,
                  titulo: 'Retirar producto',
                  mensaje: '"${p.nombre}" dejará de mostrarse en el catálogo.',
                  aceptar: 'Retirar',
                );
                if (ok) vm.retirar(p);
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
    };
  }

  Future<void> _abrirFormulario(BuildContext context, ComercioViewModel vm) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider<ComercioViewModel>.value(
        value: vm,
        child: const _DialogoProducto(),
      ),
    );
  }
}

/// Mapa pequeño con la ubicación del comercio y la distancia hasta el usuario.
/// Si no hay permiso de ubicación, muestra el mapa igualmente y la tarjeta de ayuda.
class _TarjetaUbicacion extends StatelessWidget {
  const _TarjetaUbicacion({required this.local});

  final Local local;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ubic = context.watch<UbicacionViewModel>();
    final metros = local.tieneUbicacion ? ubic.distanciaMetrosA(local.latitud!, local.longitud!) : null;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text('Ubicación del establecimiento', style: t.titleSmall)),
              if (metros != null) Pill('A ${Formato.distancia(metros)}'),
            ]),
            const SizedBox(height: 6),
            InfoRow(Icons.place_outlined, local.direccion),
            const SizedBox(height: 10),
            if (local.tieneUbicacion)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 160,
                  child: GoogleMap(
                    key: ValueKey('mapa-local-${local.id}'),
                    initialCameraPosition:
                        CameraPosition(target: LatLng(local.latitud!, local.longitud!), zoom: 15),
                    markers: {
                      Marker(
                        markerId: MarkerId('${local.id}'),
                        position: LatLng(local.latitud!, local.longitud!),
                        infoWindow: InfoWindow(title: local.nombre),
                      ),
                    },
                    myLocationEnabled: ubic.estado.concedido,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    liteModeEnabled: Platform.isAndroid,
                  ),
                ),
              )
            else
              const Notice('Este comercio aún no publicó su ubicación.'),
            const SizedBox(height: 10),
            PermisoUbicacionAviso(vm: ubic, compacto: true),
          ],
        ),
      ),
    );
  }
}

class _FilaProducto extends StatelessWidget {
  const _FilaProducto({
    required this.producto,
    required this.fotoUrl,
    required this.retirando,
    required this.alEditar,
    required this.alRetirar,
  });

  final Producto producto;
  final String? fotoUrl;
  final bool retirando;
  final VoidCallback alEditar;
  final VoidCallback alRetirar;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = producto;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: FotoProducto(productoId: p.id, categoria: p.categoria, url: fotoUrl, altura: 84, radio: 14),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nombre, style: t.titleSmall),
                  Text('${Reglas.soles(p.precioFinalCentimos)} · -${p.descuentoPorcentaje} %',
                      style: t.bodySmall),
                  Text('Stock: ${p.stock}',
                      style: t.bodySmall?.copyWith(color: HuellaColores.muted)),
                ],
              ),
            ),
            if (retirando)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else ...[
              IconButton(tooltip: 'Editar', icon: const Icon(Icons.edit_outlined), onPressed: alEditar),
              IconButton(tooltip: 'Retirar', icon: const Icon(Icons.delete_outline), onPressed: alRetirar),
            ],
          ],
        ),
      ),
    );
  }
}

class _DialogoProducto extends StatefulWidget {
  const _DialogoProducto();

  @override
  State<_DialogoProducto> createState() => _DialogoProductoState();
}

class _DialogoProductoState extends State<_DialogoProducto> {
  final ImagePicker _selector = ImagePicker();

  Future<void> _elegirFoto(ComercioViewModel vm, ImageSource origen) async {
    try {
      final archivo = await _selector.pickImage(
        source: origen,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
      );
      if (archivo != null) vm.seleccionarFoto(archivo.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la galería o la cámara. Revisa los permisos.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComercioViewModel>();
    final EdicionProducto? e = vm.estado.edicion;
    if (e == null) {
      // Guardado con éxito o cerrado: el diálogo se retira solo.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const SizedBox.shrink();
    }
    final f = e.formulario;
    final err = e.errores;

    final hayFoto = e.rutaFoto != null || (e.fotoActualUrl != null && !e.quitarFoto);

    return AlertDialog(
      title: Text(e.esCreacion ? 'Nuevo producto' : 'Editar producto'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto (Firebase Storage)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: e.rutaFoto != null
                      ? Image.file(File(e.rutaFoto!), fit: BoxFit.cover)
                      : (e.fotoActualUrl != null && !e.quitarFoto)
                          ? Image.network(e.fotoActualUrl!, fit: BoxFit.cover,
                              errorBuilder: (c, x, s) => const _SinFoto())
                          : const _SinFoto(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                OutlinedButton.icon(
                  onPressed: e.guardando ? null : () => _elegirFoto(vm, ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galería'),
                ),
                OutlinedButton.icon(
                  onPressed: e.guardando ? null : () => _elegirFoto(vm, ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Cámara'),
                ),
                if (hayFoto)
                  TextButton(onPressed: e.guardando ? null : vm.quitarFoto, child: const Text('Quitar foto')),
              ]),
              const SizedBox(height: 14),
              AppField(
                etiqueta: 'Nombre',
                valor: f.nombre,
                error: err['nombre'],
                alCambiar: (v) => vm.cambiarFormulario('nombre', (x) => x.copyWith(nombre: v)),
              ),
              const SizedBox(height: 12),
              AppField(
                etiqueta: 'Descripción (opcional)',
                valor: f.descripcion,
                lineas: 2,
                error: err['descripcion'],
                alCambiar: (v) => vm.cambiarFormulario('descripcion', (x) => x.copyWith(descripcion: v)),
              ),
              const SizedBox(height: 12),
              OptionPicker(
                etiqueta: 'Categoría',
                opciones: Catalogos.categorias,
                valor: f.categoria,
                error: err['categoria'],
                alElegir: (v) => vm.cambiarFormulario('categoria', (x) => x.copyWith(categoria: v)),
              ),
              const SizedBox(height: 12),
              OptionPicker(
                etiqueta: 'Alimentación',
                opciones: Catalogos.dietas,
                valor: f.dieta,
                error: err['dieta'],
                alElegir: (v) => vm.cambiarFormulario('dieta', (x) => x.copyWith(dieta: v)),
              ),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: AppField(
                    etiqueta: 'Precio original',
                    prefijo: 'S/ ',
                    valor: f.precioOriginal,
                    teclado: const TextInputType.numberWithOptions(decimal: true),
                    error: err['precioOriginal'],
                    alCambiar: (v) => vm.cambiarFormulario('precioOriginal', (x) => x.copyWith(precioOriginal: v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppField(
                    etiqueta: 'Precio final',
                    prefijo: 'S/ ',
                    valor: f.precioFinal,
                    teclado: const TextInputType.numberWithOptions(decimal: true),
                    error: err['precioFinal'],
                    ayuda: 'Descuento mínimo ${Reglas.descuentoMinimo} %',
                    alCambiar: (v) => vm.cambiarFormulario('precioFinal', (x) => x.copyWith(precioFinal: v)),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: AppField(
                    etiqueta: 'Stock',
                    valor: f.stock,
                    teclado: TextInputType.number,
                    error: err['stock'],
                    alCambiar: (v) => vm.cambiarFormulario('stock', (x) => x.copyWith(stock: v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppField(
                    etiqueta: 'Peso (g)',
                    valor: f.peso,
                    teclado: TextInputType.number,
                    error: err['peso'],
                    alCambiar: (v) => vm.cambiarFormulario('peso', (x) => x.copyWith(peso: v)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: e.guardando ? null : vm.cerrarEdicion, child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: e.guardando ? null : vm.guardar,
          child: e.guardando
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Guardar'),
        ),
      ],
    );
  }
}

class _SinFoto extends StatelessWidget {
  const _SinFoto();

  @override
  Widget build(BuildContext context) => Container(
        color: HuellaColores.mint,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_a_photo_outlined, color: HuellaColores.muted, size: 32),
            SizedBox(height: 4),
            Text('Sin foto propia: se usa una de referencia'),
          ],
        ),
      );
}
