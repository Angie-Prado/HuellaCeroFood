import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/conectividad/observador_conectividad.dart';
import 'core/ubicacion/servicio_ubicacion.dart';
import 'data/repository/autenticacion_repositorio.dart';
import 'data/repository/catalogo_repositorio.dart';
import 'data/repository/comercio_repositorio.dart';
import 'data/repository/favoritos_repositorio.dart';
import 'data/repository/fotos_repositorio.dart';
import 'data/repository/pedidos_repositorio.dart';
import 'di/contenedor.dart';
import 'ui/screens/autenticacion/autenticacion_screen.dart';
import 'ui/screens/home/home_shell.dart';
import 'ui/theme/huella_theme.dart';
import 'ui/viewmodel/auth/auth_view_model.dart';
import 'ui/viewmodel/catalogo/catalogo_view_model.dart';
import 'ui/viewmodel/comercio/comercio_view_model.dart';
import 'ui/viewmodel/favoritos/favoritos_view_model.dart';
import 'ui/viewmodel/mapa/mapa_view_model.dart';
import 'ui/viewmodel/navegacion/navegacion_view_model.dart';
import 'ui/viewmodel/pedidos/pedidos_view_model.dart';
import 'ui/viewmodel/principal_view_model.dart';
import 'ui/viewmodel/ubicacion/ubicacion_view_model.dart';

/// Raíz de la app. Provider se usa en dos niveles:
/// 1. Repositorios y servicios (una sola instancia, `Provider.value`).
/// 2. ViewModels. Los de sesión se crean al iniciar sesión y se destruyen al cerrarla,
///    así un usuario nuevo nunca ve datos del anterior.
class HuellaApp extends StatelessWidget {
  const HuellaApp({super.key, required this.contenedor});

  final Contenedor contenedor;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ObservadorConectividad>.value(value: contenedor.conectividad),
        Provider<ServicioUbicacion>.value(value: contenedor.ubicacion),
        Provider<AutenticacionRepositorio>.value(value: contenedor.autenticacion),
        Provider<CatalogoRepositorio>.value(value: contenedor.catalogo),
        Provider<PedidosRepositorio>.value(value: contenedor.pedidos),
        Provider<FavoritosRepositorio>.value(value: contenedor.favoritos),
        Provider<ComercioRepositorio>.value(value: contenedor.comercio),
        Provider<FotosRepositorio>.value(value: contenedor.fotos),
        ChangeNotifierProvider<AuthViewModel>(
          create: (c) => AuthViewModel(c.read<AutenticacionRepositorio>()),
        ),
      ],
      child: MaterialApp(
        title: AppConfig.nombreApp,
        debugShowCheckedModeBanner: false,
        theme: HuellaTheme.claro(),
        // Los ViewModels de sesión van por encima del Navigator para que también los
        // vean las pantallas que se abren encima (detalle, comercio).
        builder: (context, navegador) => _ProveedoresDeSesion(navegador: navegador ?? const SizedBox.shrink()),
        home: const _PuertaDeAcceso(),
      ),
    );
  }
}

class _ProveedoresDeSesion extends StatelessWidget {
  const _ProveedoresDeSesion({required this.navegador});

  final Widget navegador;

  @override
  Widget build(BuildContext context) {
    final sesion = context.select<AuthViewModel, UsuarioSesion?>((vm) => vm.estado.sesion);
    if (sesion == null) return navegador;

    return MultiProvider(
      // La clave por usuario fuerza a crear ViewModels nuevos al cambiar de cuenta.
      key: ValueKey(sesion.uid),
      providers: [
        ChangeNotifierProvider<NavegacionViewModel>(create: (_) => NavegacionViewModel()),
        ChangeNotifierProvider<PrincipalViewModel>(
          create: (c) => PrincipalViewModel(c.read<ObservadorConectividad>(), c.read<FavoritosRepositorio>()),
        ),
        ChangeNotifierProvider<UbicacionViewModel>(
          create: (c) => UbicacionViewModel(c.read<ServicioUbicacion>()),
        ),
        ChangeNotifierProvider<CatalogoViewModel>(
          create: (c) => CatalogoViewModel(
            c.read<CatalogoRepositorio>(),
            c.read<FotosRepositorio>(),
            c.read<ObservadorConectividad>(),
          ),
        ),
        ChangeNotifierProvider<MapaViewModel>(create: (c) => MapaViewModel(c.read<CatalogoRepositorio>())),
        ChangeNotifierProvider<FavoritosViewModel>(
          create: (c) => FavoritosViewModel(c.read<FavoritosRepositorio>(), c.read<CatalogoRepositorio>()),
        ),
        ChangeNotifierProvider<PedidosViewModel>(
          create: (c) => PedidosViewModel(c.read<PedidosRepositorio>(), c.read<CatalogoRepositorio>()),
        ),
        ChangeNotifierProvider<ComercioViewModel>(
          create: (c) => ComercioViewModel(
            c.read<ComercioRepositorio>(),
            c.read<CatalogoRepositorio>(),
            c.read<FotosRepositorio>(),
          ),
        ),
      ],
      child: navegador,
    );
  }
}

/// Muestra el inicio de sesión o la pantalla principal según haya sesión.
class _PuertaDeAcceso extends StatelessWidget {
  const _PuertaDeAcceso();

  @override
  Widget build(BuildContext context) {
    final haySesion = context.select<AuthViewModel, bool>((vm) => vm.estado.sesion != null);
    return haySesion ? const HomeShell() : const AutenticacionScreen();
  }
}
