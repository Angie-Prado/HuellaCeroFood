import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reglas/reglas.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/favoritos_repositorio.dart';
import '../../../data/repository/fotos_repositorio.dart';
import '../../../data/repository/pedidos_repositorio.dart';
import '../../../domain/catalogo/producto.dart';
import '../../../domain/pedidos/tipo_entrega.dart';
import '../../../core/util/formato.dart';
import '../../state/ui_state.dart';
import '../../theme/huella_theme.dart';
import '../../viewmodel/detalle/detalle_view_model.dart';
import '../../viewmodel/navegacion/navegacion_view_model.dart';
import '../../widgets/components.dart';

/// Detalle del producto y formulario de reserva.
class DetalleScreen extends StatelessWidget {
  const DetalleScreen({super.key, required this.productoId});

  final int productoId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<DetalleViewModel>(
      create: (c) => DetalleViewModel(
        productoId,
        c.read<CatalogoRepositorio>(),
        c.read<PedidosRepositorio>(),
        c.read<FavoritosRepositorio>(),
        c.read<FotosRepositorio>(),
      ),
      child: RecibirAvisos<DetalleViewModel>(
        avisos: (vm) => vm.avisos,
        hijo: const _DetalleVista(),
      ),
    );
  }
}

class _DetalleVista extends StatefulWidget {
  const _DetalleVista();

  @override
  State<_DetalleVista> createState() => _DetalleVistaState();
}

class _DetalleVistaState extends State<_DetalleVista> {
  StreamSubscription<int>? _suscripcion;

  @override
  void initState() {
    super.initState();
    final vm = context.read<DetalleViewModel>();
    // Tras reservar: cierra el detalle y abre la pestaña "Pedidos".
    _suscripcion = vm.pedidoCreado.listen((_) {
      if (!mounted) return;
      context.read<NavegacionViewModel>().irA(NavegacionViewModel.pedidos);
      Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DetalleViewModel>();
    final e = vm.estado;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle'),
        actions: [
          if (e.producto is UiExito<Producto>)
            IconButton(
              tooltip: e.esFavorito ? 'Quitar comercio de favoritos' : 'Guardar comercio en favoritos',
              icon: Icon(e.esFavorito ? Icons.favorite : Icons.favorite_border),
              onPressed: vm.alternarFavorito,
            ),
        ],
      ),
      body: switch (e.producto) {
        UiCargando<Producto>() => const LoadingState(),
        UiError<Producto>(:final error) => ErrorState(error: error, alReintentar: vm.reintentar),
        UiVacio<Producto>() => const EmptyState(titulo: 'Producto no disponible', mensaje: 'Ya no existe.'),
        UiExito<Producto>(:final datos, :final desdeCache) => _Contenido(
            vm: vm,
            producto: datos,
            desdeCache: desdeCache,
          ),
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.vm, required this.producto, required this.desdeCache});

  final DetalleViewModel vm;
  final Producto producto;
  final bool desdeCache;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = vm.estado;
    final f = e.formulario;
    final p = producto;
    final maximo = p.stock < Reglas.cantidadMaxima ? p.stock : Reglas.cantidadMaxima;
    final total = p.precioFinalCentimos * f.cantidad;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (desdeCache) ...[const CachedDataNotice(), const SizedBox(height: 12)],
        FotoProducto(productoId: p.id, categoria: p.categoria, url: e.fotoUrl, altura: 220, radio: 24),
        const SizedBox(height: 14),
        Text(p.nombre, style: t.headlineSmall),
        Text(p.localNombre, style: t.bodyMedium?.copyWith(color: HuellaColores.muted)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Pill(p.categoria),
          Pill(p.dieta),
          Pill('-${p.descuentoPorcentaje} %', fondo: HuellaColores.forest, color: Colors.white),
        ]),
        if (p.descripcion.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(p.descripcion, style: t.bodyLarge),
        ],
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(Reglas.soles(p.precioFinalCentimos), style: t.headlineSmall),
            const SizedBox(width: 10),
            Text(Reglas.soles(p.precioOriginalCentimos),
                style: t.bodyMedium?.copyWith(
                    color: HuellaColores.muted, decoration: TextDecoration.lineThrough)),
          ],
        ),
        const SizedBox(height: 10),
        InfoRow(Icons.inventory_2_outlined, p.disponible ? '${p.stock} unidades disponibles' : 'Agotado'),
        const SizedBox(height: 6),
        InfoRow(Icons.scale_outlined, '${p.pesoGramos} g por unidad'),
        const SizedBox(height: 6),
        InfoRow(Icons.update, 'Actualizado: ${Formato.fechaLegible(p.actualizadoEn)}'),
        const SizedBox(height: 22),
        const SectionHeading('Reservar'),
        const SizedBox(height: 12),
        if (!p.disponible)
          const Notice('Este producto está agotado.')
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FormSection(titulo: 'Cantidad', hijos: [
                    SelectorCantidad(
                      cantidad: f.cantidad,
                      maximo: maximo,
                      alCambiar: vm.cambiarCantidad,
                      error: f.errores['cantidad'],
                    ),
                  ]),
                  const SizedBox(height: 16),
                  FormSection(titulo: 'Entrega', hijos: [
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
                  ]),
                  const SizedBox(height: 16),
                  AppField(
                    etiqueta: 'Comentario (opcional)',
                    valor: f.comentario,
                    lineas: 2,
                    error: f.errores['comentario'],
                    alCambiar: vm.cambiarComentario,
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Text('Total', style: t.titleMedium),
                    const Spacer(),
                    Text(Reglas.soles(total), style: t.titleLarge),
                  ]),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: e.enviando ? null : vm.reservar,
                    child: e.enviando
                        ? const SizedBox(
                            height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                        : const Text('Reservar'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}
