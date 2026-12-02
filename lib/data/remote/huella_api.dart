import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

import 'dto/local_dto.dart';
import 'dto/pagina_productos_dto.dart';
import 'dto/pedido_dto.dart';
import 'dto/pedido_entrada_dto.dart';
import 'dto/producto_dto.dart';
import 'dto/producto_entrada_dto.dart';

part 'huella_api.g.dart';

/// Contrato REST consumido con Retrofit + Dio (CRUD completo del servidor `server/`).
///
/// Las cabeceras `Authorization: Bearer <token de Firebase>` las agrega un interceptor
/// de Dio (ver `cliente_dio.dart`). `X-Local-Id` identifica al comercio que publica.
///
/// El archivo `huella_api.g.dart` se genera con:
/// `dart run build_runner build --delete-conflicting-outputs`
@RestApi()
abstract class HuellaApi {
  factory HuellaApi(Dio dio, {String? baseUrl}) = _HuellaApi;

  // ---------- Locales (Read)
  @GET('locales')
  Future<List<LocalDto>> locales();

  @GET('locales/{id}/productos')
  Future<List<ProductoDto>> productosDeLocal(@Path('id') int localId);

  // ---------- Productos (Create, Read, Update, Delete)
  @GET('productos')
  Future<PaginaProductosDto> productos({
    @Query('categoria') String? categoria,
    @Query('dieta') String? dieta,
    @Query('localId') int? localId,
    @Query('pagina') required int pagina,
    @Query('tamano') required int tamano,
  });

  @GET('productos/{id}')
  Future<ProductoDto> producto(@Path('id') int id);

  @POST('productos')
  Future<ProductoDto> crearProducto(
    @Header('X-Local-Id') int localId,
    @Body() ProductoEntradaDto cuerpo,
  );

  @PUT('productos/{id}')
  Future<ProductoDto> actualizarProducto(
    @Header('X-Local-Id') int localId,
    @Path('id') int id,
    @Body() ProductoEntradaDto cuerpo,
  );

  @DELETE('productos/{id}')
  Future<void> eliminarProducto(
    @Header('X-Local-Id') int localId,
    @Path('id') int id,
  );

  // ---------- Pedidos (Create, Read, Update, Delete)
  @GET('pedidos')
  Future<List<PedidoDto>> pedidos();

  @POST('pedidos')
  Future<PedidoDto> crearPedido(@Body() PedidoEntradaDto cuerpo);

  @PUT('pedidos/{id}')
  Future<PedidoDto> actualizarPedido(
    @Path('id') int id,
    @Body() PedidoEntradaDto cuerpo,
  );

  @DELETE('pedidos/{id}')
  Future<void> cancelarPedido(@Path('id') int id);

  // ---------- Favoritos
  @GET('favoritos')
  Future<List<LocalDto>> favoritos();

  @PUT('favoritos/{localId}')
  Future<void> agregarFavorito(@Path('localId') int localId);

  @DELETE('favoritos/{localId}')
  Future<void> quitarFavorito(@Path('localId') int localId);
}
