import 'dart:async';

import 'package:huella_t3/core/conectividad/observador_conectividad.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/local/cache_catalogo.dart';
import 'package:huella_t3/data/local/cache_favoritos.dart';
import 'package:huella_t3/data/local/cache_pedidos.dart';
import 'package:huella_t3/data/remote/fuente_remota.dart';
import 'package:huella_t3/data/repository/autenticacion_repositorio.dart';
import 'package:huella_t3/data/repository/catalogo_repositorio.dart';
import 'package:huella_t3/data/repository/con_origen.dart';
import 'package:huella_t3/data/repository/favoritos_repositorio.dart';
import 'package:huella_t3/data/repository/fotos_repositorio.dart';
import 'package:huella_t3/data/repository/pedidos_repositorio.dart';
import 'package:huella_t3/domain/catalogo/filtro_catalogo.dart';
import 'package:huella_t3/domain/catalogo/local.dart';
import 'package:huella_t3/domain/catalogo/pagina_productos.dart';
import 'package:huella_t3/domain/catalogo/producto.dart';
import 'package:huella_t3/domain/comercio/producto_entrada.dart';
import 'package:huella_t3/domain/pedidos/pedido.dart';
import 'package:huella_t3/domain/pedidos/pedido_entrada.dart';
import 'package:mockito/mockito.dart';

// Mocks escritos a mano con el mismo formato que genera `build_runner` para mockito
// (`noSuchMethod` + `returnValue`). Se escriben a mano porque `Resultado` es una clase sellada y
// el generador no puede inventar un valor por defecto para ella; así las pruebas corren sin
// ejecutar ningún generador de código.

Future<Resultado<T>> _sinStub<T>() =>
    Future<Resultado<T>>.value(Fallo<T>(const ErrorDesconocido('Llamada sin stub en la prueba')));

Future<void> _vacio() => Future<void>.value();

// Nota: algunos parámetros de los mocks de caché son anulables (`List<Pedido>?`). Es una ampliación
// válida del tipo y permite usar `any` en `verifyNever(...)`.

// ---------------------------------------------------------------- Fuente remota

class MockFuenteRemota extends Mock implements FuenteRemota {
  @override
  Future<Resultado<List<Local>>> locales() => super.noSuchMethod(
        Invocation.method(#locales, []),
        returnValue: _sinStub<List<Local>>(),
        returnValueForMissingStub: _sinStub<List<Local>>(),
      ) as Future<Resultado<List<Local>>>;

  @override
  Future<Resultado<PaginaProductos>> catalogo(FiltroCatalogo filtro, int pagina, int tamano) =>
      super.noSuchMethod(
        Invocation.method(#catalogo, [filtro, pagina, tamano]),
        returnValue: _sinStub<PaginaProductos>(),
        returnValueForMissingStub: _sinStub<PaginaProductos>(),
      ) as Future<Resultado<PaginaProductos>>;

  @override
  Future<Resultado<Producto>> producto(int id) => super.noSuchMethod(
        Invocation.method(#producto, [id]),
        returnValue: _sinStub<Producto>(),
        returnValueForMissingStub: _sinStub<Producto>(),
      ) as Future<Resultado<Producto>>;

  @override
  Future<Resultado<List<Producto>>> productosDeLocal(int localId) => super.noSuchMethod(
        Invocation.method(#productosDeLocal, [localId]),
        returnValue: _sinStub<List<Producto>>(),
        returnValueForMissingStub: _sinStub<List<Producto>>(),
      ) as Future<Resultado<List<Producto>>>;

  @override
  Future<Resultado<Producto>> crearProducto(int localId, ProductoEntrada entrada) => super.noSuchMethod(
        Invocation.method(#crearProducto, [localId, entrada]),
        returnValue: _sinStub<Producto>(),
        returnValueForMissingStub: _sinStub<Producto>(),
      ) as Future<Resultado<Producto>>;

  @override
  Future<Resultado<Producto>> actualizarProducto(int localId, int id, ProductoEntrada entrada) =>
      super.noSuchMethod(
        Invocation.method(#actualizarProducto, [localId, id, entrada]),
        returnValue: _sinStub<Producto>(),
        returnValueForMissingStub: _sinStub<Producto>(),
      ) as Future<Resultado<Producto>>;

  @override
  Future<Resultado<void>> eliminarProducto(int localId, int id) => super.noSuchMethod(
        Invocation.method(#eliminarProducto, [localId, id]),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;

  @override
  Future<Resultado<List<Pedido>>> pedidos() => super.noSuchMethod(
        Invocation.method(#pedidos, []),
        returnValue: _sinStub<List<Pedido>>(),
        returnValueForMissingStub: _sinStub<List<Pedido>>(),
      ) as Future<Resultado<List<Pedido>>>;

  @override
  Future<Resultado<Pedido>> crearPedido(int productoId, PedidoEntrada entrada) => super.noSuchMethod(
        Invocation.method(#crearPedido, [productoId, entrada]),
        returnValue: _sinStub<Pedido>(),
        returnValueForMissingStub: _sinStub<Pedido>(),
      ) as Future<Resultado<Pedido>>;

  @override
  Future<Resultado<Pedido>> actualizarPedido(int id, PedidoEntrada entrada) => super.noSuchMethod(
        Invocation.method(#actualizarPedido, [id, entrada]),
        returnValue: _sinStub<Pedido>(),
        returnValueForMissingStub: _sinStub<Pedido>(),
      ) as Future<Resultado<Pedido>>;

  @override
  Future<Resultado<void>> cancelarPedido(int id) => super.noSuchMethod(
        Invocation.method(#cancelarPedido, [id]),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;

  @override
  Future<Resultado<List<Local>>> favoritos() => super.noSuchMethod(
        Invocation.method(#favoritos, []),
        returnValue: _sinStub<List<Local>>(),
        returnValueForMissingStub: _sinStub<List<Local>>(),
      ) as Future<Resultado<List<Local>>>;

  @override
  Future<Resultado<void>> agregarFavorito(int localId) => super.noSuchMethod(
        Invocation.method(#agregarFavorito, [localId]),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;

  @override
  Future<Resultado<void>> quitarFavorito(int localId) => super.noSuchMethod(
        Invocation.method(#quitarFavorito, [localId]),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;
}

// ---------------------------------------------------------------- Cachés (sqflite)

class MockCacheCatalogo extends Mock implements CacheCatalogo {
  @override
  Future<void> guardarProductos(List<Producto>? items) => super.noSuchMethod(
    Invocation.method(#guardarProductos, [items]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<void> reemplazarProductos(FiltroCatalogo filtro, List<Producto> items) => super.noSuchMethod(
    Invocation.method(#reemplazarProductos, [filtro, items]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<List<Producto>> productos(FiltroCatalogo filtro) => super.noSuchMethod(
    Invocation.method(#productos, [filtro]),
    returnValue: Future<List<Producto>>.value(<Producto>[]),
    returnValueForMissingStub: Future<List<Producto>>.value(<Producto>[]),
  ) as Future<List<Producto>>;

  @override
  Future<Producto?> producto(int id) => super.noSuchMethod(
    Invocation.method(#producto, [id]),
    returnValue: Future<Producto?>.value(null),
    returnValueForMissingStub: Future<Producto?>.value(null),
  ) as Future<Producto?>;

  @override
  Future<void> eliminarProducto(int id) => super.noSuchMethod(
    Invocation.method(#eliminarProducto, [id]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<List<Producto>> productosDeLocal(int localId) => super.noSuchMethod(
    Invocation.method(#productosDeLocal, [localId]),
    returnValue: Future<List<Producto>>.value(<Producto>[]),
    returnValueForMissingStub: Future<List<Producto>>.value(<Producto>[]),
  ) as Future<List<Producto>>;

  @override
  Future<void> reemplazarProductosDeLocal(int localId, List<Producto> items) => super.noSuchMethod(
    Invocation.method(#reemplazarProductosDeLocal, [localId, items]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<void> guardarLocales(List<Local> items) => super.noSuchMethod(
    Invocation.method(#guardarLocales, [items]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<List<Local>> locales() => super.noSuchMethod(
    Invocation.method(#locales, []),
    returnValue: Future<List<Local>>.value(<Local>[]),
    returnValueForMissingStub: Future<List<Local>>.value(<Local>[]),
  ) as Future<List<Local>>;

  @override
  Future<Producto?> guardarProductoPendiente(int localId, ProductoEntrada entrada) =>
      super.noSuchMethod(
        Invocation.method(#guardarProductoPendiente, [localId, entrada]),
        returnValue: Future<Producto?>.value(null),
        returnValueForMissingStub: Future<Producto?>.value(null),
      ) as Future<Producto?>;

  @override
  Future<Producto?> actualizarProductoPendiente(int localId, int id, ProductoEntrada entrada) =>
      super.noSuchMethod(
        Invocation.method(#actualizarProductoPendiente, [localId, id, entrada]),
        returnValue: Future<Producto?>.value(null),
        returnValueForMissingStub: Future<Producto?>.value(null),
      ) as Future<Producto?>;

  @override
  Future<List<Producto>> productosPendientes() => super.noSuchMethod(
    Invocation.method(#productosPendientes, []),
    returnValue: Future<List<Producto>>.value(<Producto>[]),
    returnValueForMissingStub: Future<List<Producto>>.value(<Producto>[]),
  ) as Future<List<Producto>>;

  @override
  Future<void> confirmarProducto(int idTemporal, Producto sincronizado) => super.noSuchMethod(
    Invocation.method(#confirmarProducto, [idTemporal, sincronizado]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;
}

class MockCachePedidos extends Mock implements CachePedidos {
  @override
  Stream<List<Pedido>> observar() => super.noSuchMethod(
    Invocation.method(#observar, []),
    returnValue: const Stream<List<Pedido>>.empty(),
    returnValueForMissingStub: const Stream<List<Pedido>>.empty(),
  ) as Stream<List<Pedido>>;

  @override
  Future<void> reemplazarTodos(List<Pedido>? items) => super.noSuchMethod(
    Invocation.method(#reemplazarTodos, [items]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<void> guardar(Pedido? pedido, {bool pendiente = false}) => super.noSuchMethod(
    Invocation.method(#guardar, [pedido], {#pendiente: pendiente}),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<void> marcarCancelado(int id, {bool pendiente = false}) => super.noSuchMethod(
    Invocation.method(#marcarCancelado, [id], {#pendiente: pendiente}),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<Pedido?> guardarPendiente(int productoId, PedidoEntrada entrada) => super.noSuchMethod(
    Invocation.method(#guardarPendiente, [productoId, entrada]),
    returnValue: Future<Pedido?>.value(null),
    returnValueForMissingStub: Future<Pedido?>.value(null),
  ) as Future<Pedido?>;

  @override
  Future<Pedido?> actualizarPendiente(int id, PedidoEntrada entrada) => super.noSuchMethod(
    Invocation.method(#actualizarPendiente, [id, entrada]),
    returnValue: Future<Pedido?>.value(null),
    returnValueForMissingStub: Future<Pedido?>.value(null),
  ) as Future<Pedido?>;

  @override
  Future<List<Pedido>> pendientes() => super.noSuchMethod(
    Invocation.method(#pendientes, []),
    returnValue: Future<List<Pedido>>.value(<Pedido>[]),
    returnValueForMissingStub: Future<List<Pedido>>.value(<Pedido>[]),
  ) as Future<List<Pedido>>;

  @override
  Future<void> confirmarPedido(int idTemporal, Pedido sincronizado) => super.noSuchMethod(
    Invocation.method(#confirmarPedido, [idTemporal, sincronizado]),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;

  @override
  Future<void> limpiar() => super.noSuchMethod(
    Invocation.method(#limpiar, []),
    returnValue: _vacio(),
    returnValueForMissingStub: _vacio(),
  ) as Future<void>;
}

class MockCacheFavoritos extends Mock implements CacheFavoritos {
  @override
  Stream<Set<int>> observarIds() => super.noSuchMethod(
        Invocation.method(#observarIds, []),
        returnValue: const Stream<Set<int>>.empty(),
        returnValueForMissingStub: const Stream<Set<int>>.empty(),
      ) as Stream<Set<int>>;

  @override
  Future<Set<int>> idsActuales() => super.noSuchMethod(
        Invocation.method(#idsActuales, []),
        returnValue: Future<Set<int>>.value(<int>{}),
        returnValueForMissingStub: Future<Set<int>>.value(<int>{}),
      ) as Future<Set<int>>;

  @override
  Future<void> marcar(int localId, {required bool favorito, required bool pendiente}) =>
      super.noSuchMethod(
        Invocation.method(#marcar, [localId], {#favorito: favorito, #pendiente: pendiente}),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;

  @override
  Future<List<FavoritoPendiente>> pendientes() => super.noSuchMethod(
        Invocation.method(#pendientes, []),
        returnValue: Future<List<FavoritoPendiente>>.value(<FavoritoPendiente>[]),
        returnValueForMissingStub: Future<List<FavoritoPendiente>>.value(<FavoritoPendiente>[]),
      ) as Future<List<FavoritoPendiente>>;

  @override
  Future<void> confirmar(int localId) => super.noSuchMethod(
        Invocation.method(#confirmar, [localId]),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;

  @override
  Future<void> descartar(int localId) => super.noSuchMethod(
        Invocation.method(#descartar, [localId]),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;

  @override
  Future<void> reemplazarSincronizados(Set<int>? ids) => super.noSuchMethod(
        Invocation.method(#reemplazarSincronizados, [ids]),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;

  @override
  Future<void> limpiar() => super.noSuchMethod(
        Invocation.method(#limpiar, []),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;
}

// ---------------------------------------------------------------- Repositorios (para ViewModels)

class MockCatalogoRepositorio extends Mock implements CatalogoRepositorio {
  @override
  Future<Resultado<PaginaProductos>> catalogo(FiltroCatalogo filtro, int pagina) => super.noSuchMethod(
        Invocation.method(#catalogo, [filtro, pagina]),
        returnValue: _sinStub<PaginaProductos>(),
        returnValueForMissingStub: _sinStub<PaginaProductos>(),
      ) as Future<Resultado<PaginaProductos>>;

  @override
  Future<Resultado<ConOrigen<Producto>>> producto(int id) => super.noSuchMethod(
        Invocation.method(#producto, [id]),
        returnValue: _sinStub<ConOrigen<Producto>>(),
        returnValueForMissingStub: _sinStub<ConOrigen<Producto>>(),
      ) as Future<Resultado<ConOrigen<Producto>>>;

  @override
  Future<Resultado<ConOrigen<List<Local>>>> locales() => super.noSuchMethod(
        Invocation.method(#locales, []),
        returnValue: _sinStub<ConOrigen<List<Local>>>(),
        returnValueForMissingStub: _sinStub<ConOrigen<List<Local>>>(),
      ) as Future<Resultado<ConOrigen<List<Local>>>>;
}

class MockPedidosRepositorio extends Mock implements PedidosRepositorio {
  @override
  Stream<List<Pedido>> get pedidos => super.noSuchMethod(
        Invocation.getter(#pedidos),
        returnValue: const Stream<List<Pedido>>.empty(),
        returnValueForMissingStub: const Stream<List<Pedido>>.empty(),
      ) as Stream<List<Pedido>>;

  @override
  Future<Resultado<void>> refrescar() => super.noSuchMethod(
        Invocation.method(#refrescar, []),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;

  @override
  Future<Resultado<Pedido>> crear(int productoId, PedidoEntrada? entrada) => super.noSuchMethod(
        Invocation.method(#crear, [productoId, entrada]),
        returnValue: _sinStub<Pedido>(),
        returnValueForMissingStub: _sinStub<Pedido>(),
      ) as Future<Resultado<Pedido>>;

  @override
  Future<Resultado<Pedido>> actualizar(int id, PedidoEntrada? entrada) => super.noSuchMethod(
        Invocation.method(#actualizar, [id, entrada]),
        returnValue: _sinStub<Pedido>(),
        returnValueForMissingStub: _sinStub<Pedido>(),
      ) as Future<Resultado<Pedido>>;

  @override
  Future<Resultado<void>> cancelar(int id) => super.noSuchMethod(
        Invocation.method(#cancelar, [id]),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;
}

class MockFavoritosRepositorio extends Mock implements FavoritosRepositorio {
  @override
  Stream<Set<int>> get favoritos => super.noSuchMethod(
        Invocation.getter(#favoritos),
        returnValue: const Stream<Set<int>>.empty(),
        returnValueForMissingStub: const Stream<Set<int>>.empty(),
      ) as Stream<Set<int>>;

  @override
  Future<Resultado<void>> refrescar() => super.noSuchMethod(
        Invocation.method(#refrescar, []),
        returnValue: _sinStub<void>(),
        returnValueForMissingStub: _sinStub<void>(),
      ) as Future<Resultado<void>>;

  @override
  Future<Resultado<bool>> alternar(int localId) => super.noSuchMethod(
        Invocation.method(#alternar, [localId]),
        returnValue: _sinStub<bool>(),
        returnValueForMissingStub: _sinStub<bool>(),
      ) as Future<Resultado<bool>>;

  @override
  Future<int> sincronizarPendientes() => super.noSuchMethod(
        Invocation.method(#sincronizarPendientes, []),
        returnValue: Future<int>.value(0),
        returnValueForMissingStub: Future<int>.value(0),
      ) as Future<int>;
}

class MockFotosRepositorio extends Mock implements FotosRepositorio {
  @override
  Future<Map<int, String>> urlsDe(Iterable<int>? productoIds) => super.noSuchMethod(
        Invocation.method(#urlsDe, [productoIds]),
        returnValue: Future<Map<int, String>>.value(<int, String>{}),
        returnValueForMissingStub: Future<Map<int, String>>.value(<int, String>{}),
      ) as Future<Map<int, String>>;

  @override
  Future<Resultado<String>> subir({
    required String rutaArchivo,
    required int localId,
    required int productoId,
  }) =>
      super.noSuchMethod(
        Invocation.method(#subir, [], {#rutaArchivo: rutaArchivo, #localId: localId, #productoId: productoId}),
        returnValue: _sinStub<String>(),
        returnValueForMissingStub: _sinStub<String>(),
      ) as Future<Resultado<String>>;

  @override
  Future<void> eliminar(int productoId) => super.noSuchMethod(
        Invocation.method(#eliminar, [productoId]),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;
}

class MockAutenticacionRepositorio extends Mock implements AutenticacionRepositorio {
  @override
  UsuarioSesion? get usuarioActual => super.noSuchMethod(
        Invocation.getter(#usuarioActual),
        returnValue: null,
        returnValueForMissingStub: null,
      ) as UsuarioSesion?;

  @override
  Stream<UsuarioSesion?> get sesion => super.noSuchMethod(
        Invocation.getter(#sesion),
        returnValue: const Stream<UsuarioSesion?>.empty(),
        returnValueForMissingStub: const Stream<UsuarioSesion?>.empty(),
      ) as Stream<UsuarioSesion?>;

  @override
  Future<Resultado<UsuarioSesion>> iniciarSesion(String correo, String contrasena) => super.noSuchMethod(
        Invocation.method(#iniciarSesion, [correo, contrasena]),
        returnValue: _sinStub<UsuarioSesion>(),
        returnValueForMissingStub: _sinStub<UsuarioSesion>(),
      ) as Future<Resultado<UsuarioSesion>>;

  @override
  Future<Resultado<UsuarioSesion>> registrar(String correo, String contrasena) => super.noSuchMethod(
        Invocation.method(#registrar, [correo, contrasena]),
        returnValue: _sinStub<UsuarioSesion>(),
        returnValueForMissingStub: _sinStub<UsuarioSesion>(),
      ) as Future<Resultado<UsuarioSesion>>;

  @override
  Future<void> cerrarSesion() => super.noSuchMethod(
        Invocation.method(#cerrarSesion, []),
        returnValue: _vacio(),
        returnValueForMissingStub: _vacio(),
      ) as Future<void>;

  @override
  Future<String?> obtenerToken() => super.noSuchMethod(
        Invocation.method(#obtenerToken, []),
        returnValue: Future<String?>.value(null),
        returnValueForMissingStub: Future<String?>.value(null),
      ) as Future<String?>;
}

// ---------------------------------------------------------------- Conectividad falsa

class ConectividadFalsa implements ObservadorConectividad {
  ConectividadFalsa({bool conectado = true}) : _conectado = conectado;

  final StreamController<bool> _controlador = StreamController<bool>.broadcast();
  bool _conectado;

  @override
  bool get conectado => _conectado;

  @override
  Stream<bool> get cambios => _controlador.stream;

  void cambiarA(bool conectado) {
    _conectado = conectado;
    _controlador.add(conectado);
  }

  Future<void> cerrar() => _controlador.close();
}

/// Espera que no demora: las pruebas de reintentos no deben dormir de verdad.
Future<void> esperaInstantanea(int milisegundos) async {}
