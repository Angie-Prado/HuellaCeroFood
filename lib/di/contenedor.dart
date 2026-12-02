import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../core/conectividad/observador_conectividad.dart';
import '../core/ubicacion/servicio_ubicacion.dart';
import '../data/firebase/almacenamiento_fotos.dart';
import '../data/firebase/fotos_producto_firestore.dart';
import '../data/firebase/perfil_firestore.dart';
import '../data/local/cache_catalogo_sqflite.dart';
import '../data/local/cache_favoritos_sqflite.dart';
import '../data/local/cache_pedidos_sqflite.dart';
import '../data/local/huella_database.dart';
import '../data/remote/cliente_dio.dart';
import '../data/remote/fuente_remota.dart';
import '../data/remote/fuente_remota_retrofit.dart';
import '../data/remote/huella_api.dart';
import '../data/repository/autenticacion_repositorio.dart';
import '../data/repository/autenticacion_repositorio_impl.dart';
import '../data/repository/catalogo_repositorio.dart';
import '../data/repository/catalogo_repositorio_impl.dart';
import '../data/repository/comercio_repositorio.dart';
import '../data/repository/comercio_repositorio_impl.dart';
import '../data/repository/favoritos_repositorio.dart';
import '../data/repository/favoritos_repositorio_impl.dart';
import '../data/repository/fotos_repositorio.dart';
import '../data/repository/fotos_repositorio_impl.dart';
import '../data/repository/pedidos_repositorio.dart';
import '../data/repository/pedidos_repositorio_impl.dart';
import '../data/repository/sincronizacion_repositorio.dart';

/// Contenedor de dependencias manual (composition root): crea una sola instancia de cada pieza
/// y la comparte. Las capas superiores reciben interfaces, no implementaciones concretas.
/// Se entrega a los ViewModels mediante `Provider` (ver `app.dart`).
class Contenedor {
  Contenedor._({
    required this.conectividad,
    required this.ubicacion,
    required this.autenticacion,
    required this.catalogo,
    required this.pedidos,
    required this.favoritos,
    required this.comercio,
    required this.fotos,
    required this.sincronizacion,
  });

  final ObservadorConectividad conectividad;
  final ServicioUbicacion ubicacion;
  final AutenticacionRepositorio autenticacion;
  final CatalogoRepositorio catalogo;
  final PedidosRepositorio pedidos;
  final FavoritosRepositorio favoritos;
  final ComercioRepositorio comercio;
  final FotosRepositorio fotos;
  final SincronizacionRepositorio sincronizacion;

  /// Debe llamarse después de `Firebase.initializeApp()`.
  static Future<Contenedor> crear() async {
    final db = await HuellaDatabase.abrir();
    final cacheCatalogo = CacheCatalogoSqflite(db);
    final cachePedidos = CachePedidosSqflite(db);
    final cacheFavoritos = CacheFavoritosSqflite(db);

    late final AutenticacionRepositorio autenticacion;

    final dio = crearDio(
      urlBase: AppConfig.apiBaseUrl,
      obtenerToken: () => autenticacion.obtenerToken(),
      registrarTrafico: kDebugMode,
    );
    final FuenteRemota remota = FuenteRemotaRetrofit(HuellaApi(dio));

    autenticacion = AutenticacionRepositorioImpl(
      PerfilFirestore(),
      // Al cerrar sesión se borran los datos del usuario guardados en el teléfono.
      alCerrarSesion: () async {
        await cachePedidos.limpiar();
        await cacheFavoritos.limpiar();
      },
    );

    final conectividad = ObservadorConectividadPlus();
    final favoritos = FavoritosRepositorioImpl(remota, cacheFavoritos);

    final sincronizacion = SincronizacionRepositorio(
      conectividad: conectividad,
      remota: remota,
      cacheCatalogo: cacheCatalogo,
      cachePedidos: cachePedidos,
      favoritos: favoritos,
    )..iniciar();

    return Contenedor._(
      conectividad: conectividad,
      ubicacion: ServicioUbicacionGeolocator(),
      autenticacion: autenticacion,
      catalogo: CatalogoRepositorioImpl(remota, cacheCatalogo),
      pedidos: PedidosRepositorioImpl(remota, cachePedidos),
      favoritos: favoritos,
      comercio: ComercioRepositorioImpl(remota, cacheCatalogo),
      fotos: FotosRepositorioImpl(AlmacenamientoFotos(), FotosProductoFirestore(), autenticacion),
      sincronizacion: sincronizacion,
    );
  }
}