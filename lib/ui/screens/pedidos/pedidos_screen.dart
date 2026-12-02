import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reglas/reglas.dart';
import '../../../core/util/formato.dart';
import '../../../domain/pedidos/estado_pedido.dart';
import '../../../domain/pedidos/pedido.dart';
import '../../../domain/pedidos/tipo_entrega.dart';
import '../../state/ui_state.dart';
import '../../theme/huella_theme.dart';
import '../../viewmodel/pedidos/pedidos_ui_state.dart';
import '../../viewmodel/pedidos/pedidos_view_model.dart';
import '../../widgets/components.dart';

/// Pedidos del usuario: ver, editar (mientras estén reservados) y cancelar.
class PedidosScreen extends StatelessWidget {
  const PedidosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PedidosViewModel>();
    final e = vm.estado;

    return RecibirAvisos<PedidosViewModel>(
      avisos: (v) => v.avisos,
      hijo: Stack(
        children: [
          switch (e.lista) {
            UiCargando<List<Pedido>>() => const LoadingState(),
            UiError<List<Pedido>>(:final error) => ErrorState(error: error, alReintentar: vm.refrescar),
            UiVacio<List<Pedido>>() => RefreshIndicator(
                onRefresh: vm.refrescar,
                child: LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: c.maxHeight,
                      child: const EmptyState(
                        titulo: 'Sin pedidos',
                        mensaje: 'Reserva un producto y aparecerá aquí.',
                        icono: Icons.receipt_long_outlined,
                      ),
                    ),
                  ),
                ),
              ),
            UiExito<List<Pedido>>(:final datos) => RefreshIndicator(
                onRefresh: vm.refrescar,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: datos.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return const ScreenHeading('Mis pedidos', subtitulo: 'Desliza hacia abajo para actualizar');
                    }
                    final p = datos[i - 1];
                    return _TarjetaPedido(
                      pedido: p,
                      cancelando: e.cancelandoId == p.id,
                      alEditar: () async {
                        await vm.abrirEdicion(p);
                        if (!context.mounted) return;
                        await showDialog<void>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => ChangeNotifierProvider<PedidosViewModel>.value(
                            value: vm,
                            child: const _DialogoEdicion(),
                          ),
                        );
                      },
                      alCancelar: () async {
                        final ok = await confirmar(
                          context,
                          titulo: 'Cancelar pedido',
                          mensaje: 'Las unidades de "${p.productoNombre}" volverán al stock.',
                          aceptar: 'Cancelar pedido',
                        );
                        if (ok) vm.cancelar(p);
                      },
                    );
                  },
                ),
              ),
          },
          if (e.refrescando) const Align(alignment: Alignment.topCenter, child: LinearProgressIndicator(minHeight: 2)),
        ],
      ),
    );
  }
}

class _TarjetaPedido extends StatelessWidget {
  const _TarjetaPedido({
    required this.pedido,
    required this.cancelando,
    required this.alEditar,
    required this.alCancelar,
  });

  final Pedido pedido;
  final bool cancelando;
  final VoidCallback alEditar;
  final VoidCallback alCancelar;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = pedido;
    final (fondo, color) = switch (p.estado) {
      EstadoPedido.reservado => (HuellaColores.leaf, HuellaColores.forest),
      EstadoPedido.completado => (HuellaColores.mint, HuellaColores.forest),
      EstadoPedido.cancelado => (cs.errorContainer, cs.onErrorContainer),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(p.productoNombre, style: t.titleMedium)),
              Pill(p.estado.etiqueta, fondo: fondo, color: color),
            ]),
            Text(p.localNombre, style: t.bodySmall?.copyWith(color: HuellaColores.muted)),
            const SizedBox(height: 10),
            InfoRow(Icons.shopping_basket_outlined,
                '${p.cantidad} × ${Reglas.soles(p.precioUnitarioCentimos)} = ${Reglas.soles(p.totalCentimos)}'),
            const SizedBox(height: 4),
            InfoRow(
              p.tipoEntrega == TipoEntrega.delivery ? Icons.delivery_dining_outlined : Icons.storefront_outlined,
              p.tipoEntrega == TipoEntrega.delivery && p.direccionEntrega != null
                  ? '${p.tipoEntrega.etiqueta}: ${p.direccionEntrega}'
                  : p.tipoEntrega.etiqueta,
            ),
            if (p.comentario.isNotEmpty) ...[const SizedBox(height: 4), InfoRow(Icons.notes, p.comentario)],
            const SizedBox(height: 4),
            InfoRow(Icons.event, Formato.fechaLegible(p.creadoEn)),
            if (p.editable) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: cancelando ? null : alEditar,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: cancelando ? null : alCancelar,
                    icon: cancelando
                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.close),
                    label: const Text('Cancelar'),
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class _DialogoEdicion extends StatelessWidget {
  const _DialogoEdicion();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PedidosViewModel>();
    final EdicionPedido? e = vm.estado.edicion;
    // Si la edición se cerró (guardada con éxito), el diálogo se retira solo.
    if (e == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
      });
      return const SizedBox.shrink();
    }
    final f = e.formulario;
    final maximo = e.stockDisponible < Reglas.cantidadMaxima ? e.stockDisponible : Reglas.cantidadMaxima;

    return AlertDialog(
      title: Text('Editar pedido #${e.pedido.id}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(e.pedido.productoNombre, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 12),
              SelectorCantidad(
                cantidad: f.cantidad,
                maximo: maximo < 1 ? 1 : maximo,
                alCambiar: vm.cambiarCantidad,
                error: f.errores['cantidad'],
              ),
              const SizedBox(height: 12),
              Row(children: [
                OpcionEntrega(
                  titulo: TipoEntrega.recojo.etiqueta,
                  icono: Icons.storefront_outlined,
                  seleccionada: f.tipoEntrega == TipoEntrega.recojo,
                  alElegir: () => vm.cambiarTipoEntrega(TipoEntrega.recojo),
                ),
                const SizedBox(width: 10),
                OpcionEntrega(
                  titulo: TipoEntrega.delivery.etiqueta,
                  icono: Icons.delivery_dining_outlined,
                  seleccionada: f.tipoEntrega == TipoEntrega.delivery,
                  alElegir: () => vm.cambiarTipoEntrega(TipoEntrega.delivery),
                ),
              ]),
              if (f.tipoEntrega == TipoEntrega.delivery) ...[
                const SizedBox(height: 12),
                AppField(
                  etiqueta: 'Dirección de entrega',
                  valor: f.direccion,
                  error: f.errores['direccion'],
                  alCambiar: vm.cambiarDireccion,
                ),
              ],
              const SizedBox(height: 12),
              AppField(
                etiqueta: 'Comentario (opcional)',
                valor: f.comentario,
                lineas: 2,
                error: f.errores['comentario'],
                alCambiar: vm.cambiarComentario,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: e.guardando
              ? null
              : () {
                  vm.cerrarEdicion();
                },
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: e.guardando ? null : vm.guardarEdicion,
          child: e.guardando
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Guardar'),
        ),
      ],
    );
  }
}
