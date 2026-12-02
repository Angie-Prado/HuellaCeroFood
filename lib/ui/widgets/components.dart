import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/resultado/app_error.dart';
import '../../domain/catalogo/producto.dart';
import '../state/aviso.dart';
import '../theme/huella_theme.dart';

/// Etiqueta redondeada (categoría, dieta, estado, descuento).
class Pill extends StatelessWidget {
  const Pill(this.texto, {super.key, this.fondo, this.color});

  final String texto;
  final Color? fondo;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo ?? HuellaColores.mint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color ?? HuellaColores.forest,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class ScreenHeading extends StatelessWidget {
  const ScreenHeading(this.titulo, {super.key, this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: t.headlineSmall),
        if (subtitulo != null) ...[
          const SizedBox(height: 4),
          Text(subtitulo!, style: t.bodyMedium?.copyWith(color: HuellaColores.muted)),
        ],
      ],
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) =>
      Text(texto, style: Theme.of(context).textTheme.titleMedium);
}

/// Mensaje destacado dentro de una pantalla (error o información).
class Notice extends StatelessWidget {
  const Notice(this.texto, {super.key, this.esError = false, this.accion, this.etiquetaAccion});

  final String texto;
  final bool esError;
  final VoidCallback? accion;
  final String? etiquetaAccion;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fondo = esError ? cs.errorContainer : HuellaColores.mint;
    final color = esError ? cs.onErrorContainer : HuellaColores.forest;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(esError ? Icons.error_outline : Icons.info_outline, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: TextStyle(color: color))),
          if (accion != null && etiquetaAccion != null)
            TextButton(onPressed: accion, child: Text(etiquetaAccion!)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.titulo, required this.mensaje, this.icono = Icons.inbox_outlined});

  final String titulo;
  final String mensaje;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: HuellaColores.muted),
            const SizedBox(height: 12),
            Text(titulo, style: t.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(mensaje,
                style: t.bodyMedium?.copyWith(color: HuellaColores.muted), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
      );
}

/// Error de carga: si es de red, ofrece reintentar.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.alReintentar});

  final AppError error;
  final VoidCallback? alReintentar;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(error.esDeRed ? Icons.cloud_off_outlined : Icons.error_outline,
                size: 48, color: HuellaColores.muted),
            const SizedBox(height: 12),
            Text(error.mensajeUsuario, style: t.bodyLarge, textAlign: TextAlign.center),
            if (alReintentar != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: alReintentar,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Avisa que los datos mostrados son una copia guardada en el teléfono.
class CachedDataNotice extends StatelessWidget {
  const CachedDataNotice({super.key});

  @override
  Widget build(BuildContext context) =>
      const Notice('Sin conexión: mostrando los últimos datos guardados en tu teléfono.');
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(Icons.wifi_off, size: 16, color: Theme.of(context).colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Text(
            'Sin conexión',
            style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}

/// Foto del producto: la de Firebase Storage si existe; si no, una foto de referencia incluida en la app.
class FotoProducto extends StatelessWidget {
  const FotoProducto({
    super.key,
    required this.productoId,
    required this.categoria,
    this.url,
    this.altura = 140,
    this.radio = 16,
  });

  final int productoId;
  final String categoria;
  final String? url;
  final double altura;
  final double radio;

  static const _porCategoria = {
    'Panadería': 'assets/images/food_bread.jpg',
    'Comida preparada': 'assets/images/food_bowl.jpg',
    'Postres': 'assets/images/food_cake.jpg',
    'Bebidas': 'assets/images/food_sandwich.jpg',
    'Frutas y verduras': 'assets/images/food_salad.jpg',
  };

  @override
  Widget build(BuildContext context) {
    final referencia = _porCategoria[categoria] ?? 'assets/images/food_bowl.jpg';
    final imagenReferencia = Image.asset(referencia, height: altura, width: double.infinity, fit: BoxFit.cover);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox(
        height: altura,
        width: double.infinity,
        child: url == null
            ? imagenReferencia
            : Image.network(
                url!,
                height: altura,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (c, hijo, progreso) => progreso == null ? hijo : imagenReferencia,
                errorBuilder: (c, e, s) => imagenReferencia,
              ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.icono, this.texto, {super.key});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 18, color: HuellaColores.muted),
        const SizedBox(width: 8),
        Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}

/// Fila horizontal de filtros (chips) con la opción "Todas".
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.opciones,
    required this.seleccion,
    required this.alElegir,
    this.etiquetaTodas = 'Todas',
  });

  final List<String> opciones;
  final String? seleccion;
  final ValueChanged<String?> alElegir;
  final String etiquetaTodas;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(etiquetaTodas),
              selected: seleccion == null,
              onSelected: (_) => alElegir(null),
            ),
          ),
          for (final o in opciones)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(o),
                selected: seleccion == o,
                onSelected: (_) => alElegir(o),
              ),
            ),
        ],
      ),
    );
  }
}

class FormSection extends StatelessWidget {
  const FormSection({super.key, required this.titulo, required this.hijos});

  final String titulo;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        ...hijos,
      ],
    );
  }
}

/// Campo de texto con etiqueta, error y texto de ayuda. Mantiene su propio controlador
/// y solo lo sincroniza cuando el valor cambia desde el ViewModel.
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.alCambiar,
    this.error,
    this.ayuda,
    this.teclado,
    this.lineas = 1,
    this.oculto = false,
    this.habilitado = true,
    this.prefijo,
  });

  final String etiqueta;
  final String valor;
  final ValueChanged<String> alCambiar;
  final String? error;
  final String? ayuda;
  final TextInputType? teclado;
  final int lineas;
  final bool oculto;
  final bool habilitado;
  final String? prefijo;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late final TextEditingController _controlador = TextEditingController(text: widget.valor);

  @override
  void didUpdateWidget(AppField anterior) {
    super.didUpdateWidget(anterior);
    if (widget.valor != _controlador.text) {
      _controlador.value = TextEditingValue(
        text: widget.valor,
        selection: TextSelection.collapsed(offset: widget.valor.length),
      );
    }
  }

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controlador,
      onChanged: widget.alCambiar,
      keyboardType: widget.teclado,
      minLines: widget.lineas,
      maxLines: widget.oculto ? 1 : widget.lineas,
      obscureText: widget.oculto,
      enabled: widget.habilitado,
      decoration: InputDecoration(
        labelText: widget.etiqueta,
        errorText: widget.error,
        helperText: widget.ayuda,
        helperMaxLines: 2,
        prefixText: widget.prefijo,
      ),
    );
  }
}

/// Lista desplegable de opciones de texto (categoría, dieta, tienda).
class OptionPicker extends StatelessWidget {
  const OptionPicker({
    super.key,
    required this.etiqueta,
    required this.opciones,
    required this.valor,
    required this.alElegir,
    this.error,
  });

  final String etiqueta;
  final List<String> opciones;
  final String valor;
  final ValueChanged<String> alElegir;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: opciones.contains(valor) ? valor : null,
      decoration: InputDecoration(labelText: etiqueta, errorText: error),
      items: [for (final o in opciones) DropdownMenuItem(value: o, child: Text(o))],
      onChanged: (v) {
        if (v != null) alElegir(v);
      },
    );
  }
}

/// Selector de cantidad con botones − / +.
class SelectorCantidad extends StatelessWidget {
  const SelectorCantidad({
    super.key,
    required this.cantidad,
    required this.maximo,
    required this.alCambiar,
    this.error,
  });

  final int cantidad;
  final int maximo;
  final ValueChanged<int> alCambiar;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton.outlined(
              tooltip: 'Menos',
              onPressed: cantidad > 1 ? () => alCambiar(cantidad - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 56,
              child: Text('$cantidad',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            ),
            IconButton.outlined(
              tooltip: 'Más',
              onPressed: cantidad < maximo ? () => alCambiar(cantidad + 1) : null,
              icon: const Icon(Icons.add),
            ),
            const SizedBox(width: 12),
            Text('Máx. $maximo',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: HuellaColores.muted)),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(error!, style: TextStyle(color: cs.error, fontSize: 12)),
          ),
      ],
    );
  }
}

/// Opción de entrega (recojo / delivery) como tarjeta seleccionable.
class OpcionEntrega extends StatelessWidget {
  const OpcionEntrega({
    super.key,
    required this.titulo,
    required this.seleccionada,
    required this.alElegir,
    required this.icono,
  });

  final String titulo;
  final bool seleccionada;
  final VoidCallback alElegir;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: alElegir,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: seleccionada ? HuellaColores.leaf : Colors.white,
            border: Border.all(color: seleccionada ? HuellaColores.forest : HuellaColores.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(icono, color: HuellaColores.forest),
              const SizedBox(height: 4),
              Text(titulo, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

/// Diálogo de confirmación. Devuelve `true` si el usuario acepta.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String aceptar = 'Aceptar',
  String cancelar = 'Volver',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(cancelar)),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(aceptar),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Muestra en un SnackBar los avisos que emite un ViewModel de tipo `T`.
/// Reemplaza al `LaunchedEffect` que recogía el Channel en Compose.
class RecibirAvisos<T> extends StatefulWidget {
  const RecibirAvisos({super.key, required this.avisos, required this.hijo});

  final Stream<Aviso> Function(T viewModel) avisos;
  final Widget hijo;

  @override
  State<RecibirAvisos<T>> createState() => _RecibirAvisosState<T>();
}

class _RecibirAvisosState<T> extends State<RecibirAvisos<T>> {
  StreamSubscription<Aviso>? _suscripcion;
  T? _vm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final vm = context.read<T>();
    if (!identical(vm, _vm)) {
      _suscripcion?.cancel();
      _vm = vm;
      _suscripcion = widget.avisos(vm).listen((aviso) {
        if (!mounted) return;
        final cs = Theme.of(context).colorScheme;
        final mensajero = ScaffoldMessenger.of(context);
        mensajero.hideCurrentSnackBar();
        mensajero.showSnackBar(SnackBar(
          content: Text(aviso.texto, style: TextStyle(color: aviso.esError ? cs.onErrorContainer : null)),
          backgroundColor: aviso.esError ? cs.errorContainer : null,
        ));
      });
    }
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.hijo;
}

/// Ejecuta [alReanudar] cuando la app vuelve a primer plano (por ejemplo, tras cambiar el
/// permiso de ubicación desde Ajustes).
class AlReanudar extends StatefulWidget {
  const AlReanudar({super.key, required this.alReanudar, required this.hijo});

  final VoidCallback alReanudar;
  final Widget hijo;

  @override
  State<AlReanudar> createState() => _AlReanudarState();
}

class _AlReanudarState extends State<AlReanudar> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) widget.alReanudar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.hijo;
}

/// Tarjeta de producto del catálogo.
class TarjetaProducto extends StatelessWidget {
  const TarjetaProducto({super.key, required this.producto, required this.fotoUrl, required this.alAbrir});

  final Producto producto;
  final String? fotoUrl;
  final VoidCallback alAbrir;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = producto;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alAbrir,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  FotoProducto(productoId: p.id, categoria: p.categoria, url: fotoUrl),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Pill('-${p.descuentoPorcentaje} %',
                        fondo: HuellaColores.forest, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(p.nombre, style: t.titleMedium),
              Text(p.localNombre, style: t.bodySmall?.copyWith(color: HuellaColores.muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [Pill(p.categoria), Pill(p.dieta)]),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(_soles(p.precioFinalCentimos), style: t.titleLarge),
                  const SizedBox(width: 8),
                  Text(
                    _soles(p.precioOriginalCentimos),
                    style: t.bodySmall?.copyWith(
                        color: HuellaColores.muted, decoration: TextDecoration.lineThrough),
                  ),
                  const Spacer(),
                  Text(
                    p.disponible ? '${p.stock} disp.' : 'Agotado',
                    style: t.labelMedium?.copyWith(
                        color: p.disponible ? HuellaColores.forest : Theme.of(context).colorScheme.error),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _soles(int c) => 'S/ ${(c / 100).toStringAsFixed(2)}';
}
