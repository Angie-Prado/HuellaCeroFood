import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/catalogo/local.dart';
import '../../state/ui_state.dart';
import '../../theme/huella_theme.dart';
import '../../viewmodel/favoritos/favoritos_view_model.dart';
import '../../widgets/components.dart';
import '../catalogo/catalogo_screen.dart';

/// Comercios guardados como favoritos. Funciona sin conexión con los datos guardados.
class FavoritosScreen extends StatelessWidget {
  const FavoritosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FavoritosViewModel>();
    return RecibirAvisos<FavoritosViewModel>(
      avisos: (v) => v.avisos,
      hijo: switch (vm.estado) {
        UiCargando<List<Local>>() => const LoadingState(),
        UiError<List<Local>>(:final error) => ErrorState(error: error, alReintentar: vm.reintentar),
        UiVacio<List<Local>>() => const EmptyState(
            titulo: 'Aún no tienes favoritos',
            mensaje: 'Abre un producto y toca el corazón para guardar su comercio.',
            icono: Icons.favorite_border,
          ),
        UiExito<List<Local>>(:final datos, :final desdeCache) => ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: datos.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              if (i == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ScreenHeading('Favoritos', subtitulo: 'Tus comercios guardados'),
                    if (desdeCache) ...[const SizedBox(height: 12), const CachedDataNotice()],
                  ],
                );
              }
              final l = datos[i - 1];
              return _TarjetaFavorito(local: l, alQuitar: () => vm.quitar(l.id));
            },
          ),
      },
    );
  }
}

class _TarjetaFavorito extends StatelessWidget {
  const _TarjetaFavorito({required this.local, required this.alQuitar});

  final Local local;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => LocalScreen(local: local))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(local.nombre, style: t.titleMedium),
                    const SizedBox(height: 4),
                    Pill(local.categoria),
                    const SizedBox(height: 8),
                    InfoRow(Icons.place_outlined, local.direccion),
                    const SizedBox(height: 4),
                    InfoRow(Icons.schedule, local.horario),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Quitar de favoritos',
                icon: const Icon(Icons.favorite, color: HuellaColores.forest),
                onPressed: alQuitar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
