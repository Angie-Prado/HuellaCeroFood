import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/catalogo/catalogos.dart';
import '../../../domain/catalogo/local.dart';
import '../../../domain/catalogo/producto.dart';
import '../../../data/repository/catalogo_repositorio.dart';
import '../../../data/repository/fotos_repositorio.dart';
import '../../../core/conectividad/observador_conectividad.dart';
import '../../../domain/catalogo/filtro_catalogo.dart';
import '../../state/ui_state.dart';
import '../../viewmodel/catalogo/catalogo_view_model.dart';
import '../../widgets/components.dart';
import '../detalle/detalle_screen.dart';

/// Catálogo con filtros y paginación. Usa el `CatalogoViewModel` que haya en el contexto
/// (el principal, o el de un comercio cuando se abre desde [LocalScreen]).
class CatalogoScreen extends StatelessWidget {
  const CatalogoScreen({super.key, this.titulo = 'Excedentes disponibles', this.subtitulo});

  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CatalogoViewModel>();
    final e = vm.estado;
    final contenido = e.contenido;

    Widget cuerpo;
    switch (contenido) {
      case UiCargando<List<Producto>>():
        cuerpo = const LoadingState();
      case UiError<List<Producto>>(:final error):
        cuerpo = ErrorState(error: error, alReintentar: vm.reintentar);
      case UiVacio<List<Producto>>():
        cuerpo = const EmptyState(
          titulo: 'No hay productos',
          mensaje: 'Prueba con otro filtro o vuelve más tarde.',
          icono: Icons.search_off,
        );
      case UiExito<List<Producto>>(:final datos, :final desdeCache):
        cuerpo = NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.pixels >= n.metrics.maxScrollExtent - 300) vm.cargarMas();
            return false;
          },
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: datos.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              if (i == datos.length) return _Pie(vm: vm, mostrados: datos.length);
              final p = datos[i];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (i == 0 && desdeCache) ...[const CachedDataNotice(), const SizedBox(height: 12)],
                  TarjetaProducto(
                    producto: p,
                    fotoUrl: e.fotos[p.id],
                    alAbrir: () => abrirDetalle(context, p.id),
                  ),
                ],
              );
            },
          ),
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: ScreenHeading(titulo, subtitulo: subtitulo),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ChoiceRow(
            opciones: Catalogos.categorias,
            seleccion: e.filtro.categoria,
            alElegir: vm.seleccionarCategoria,
            etiquetaTodas: 'Todas',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: ChoiceRow(
            opciones: Catalogos.dietas,
            seleccion: e.filtro.dieta,
            alElegir: vm.seleccionarDieta,
            etiquetaTodas: 'Cualquier dieta',
          ),
        ),
        if (e.refrescando) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: vm.refrescar,
            // El indicador necesita un hijo desplazable: los estados sin lista se envuelven.
            child: contenido is UiExito<List<Producto>>
                ? cuerpo
                : LayoutBuilder(
                    builder: (context, c) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(height: c.maxHeight, child: cuerpo),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

void abrirDetalle(BuildContext context, int productoId) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DetalleScreen(productoId: productoId)));
}

class _Pie extends StatelessWidget {
  const _Pie({required this.vm, required this.mostrados});

  final CatalogoViewModel vm;
  final int mostrados;

  @override
  Widget build(BuildContext context) {
    final e = vm.estado;
    final t = Theme.of(context).textTheme;
    if (e.cargandoMas) {
      return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
    }
    if (e.errorPaginacion != null) {
      return Notice(e.errorPaginacion!, esError: true, accion: vm.cargarMas, etiquetaAccion: 'Reintentar');
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        e.hayMas ? 'Desliza para ver más' : 'Mostrando $mostrados de ${e.total}',
        textAlign: TextAlign.center,
        style: t.bodySmall,
      ),
    );
  }
}

/// Productos de un comercio concreto (se abre desde el mapa o desde favoritos).
class LocalScreen extends StatelessWidget {
  const LocalScreen({super.key, required this.local});

  final Local local;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CatalogoViewModel>(
      create: (c) => CatalogoViewModel(
        c.read<CatalogoRepositorio>(),
        c.read<FotosRepositorio>(),
        c.read<ObservadorConectividad>(),
        filtroInicial: FiltroCatalogo(localId: local.id),
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(local.nombre)),
        body: CatalogoScreen(titulo: local.nombre, subtitulo: '${local.direccion} · ${local.horario}'),
      ),
    );
  }
}
