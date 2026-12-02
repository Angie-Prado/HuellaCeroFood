import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../viewmodel/auth/auth_view_model.dart';
import '../../viewmodel/navegacion/navegacion_view_model.dart';
import '../../viewmodel/principal_view_model.dart';
import '../../widgets/components.dart';
import '../catalogo/catalogo_screen.dart';
import '../comercio/comercio_screen.dart';
import '../favoritos/favoritos_screen.dart';
import '../mapa/mapa_screen.dart';
import '../pedidos/pedidos_screen.dart';

/// Pantalla principal: encabezado, aviso sin conexión, 5 pestañas y barra inferior.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavegacionViewModel>();
    final conectado = context.select<PrincipalViewModel, bool>((p) => p.conectado);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.nombreApp),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final ok = await confirmar(
                context,
                titulo: 'Cerrar sesión',
                mensaje: 'Se borrarán de este teléfono tus pedidos y favoritos guardados.',
                aceptar: 'Cerrar sesión',
                cancelar: 'Cancelar',
              );
              if (ok && context.mounted) context.read<AuthViewModel>().cerrarSesion();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (!conectado) const OfflineBanner(),
          Expanded(
            child: IndexedStack(
              index: nav.indice,
              children: const [
                CatalogoScreen(),
                MapaScreen(),
                FavoritosScreen(),
                PedidosScreen(),
                ComercioScreen(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: nav.indice,
        onDestinationSelected: nav.irA,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explorar'),
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Mapa'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Favoritos'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Pedidos'),
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Comercio'),
        ],
      ),
    );
  }
}
