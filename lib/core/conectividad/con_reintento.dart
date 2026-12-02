import '../resultado/resultado.dart';

/// Espera entre reintentos (en milisegundos); las pruebas la reemplazan para no demorar.
typedef Espera = Future<void> Function(int milisegundos);

Future<void> esperaReal(int milisegundos) =>
    Future<void>.delayed(Duration(milliseconds: milisegundos));

/// Reintenta una operación de solo lectura cuando falla por red, con espera exponencial
/// (500 ms, 1 s, ...). No reintenta errores HTTP: repetirlos daría el mismo resultado.
Future<Resultado<T>> conReintento<T>(
  Future<Resultado<T>> Function() bloque, {
  int intentos = 3,
  int esperaInicialMs = 500,
  Espera esperar = esperaReal,
}) async {
  assert(intentos >= 1);
  var espera = esperaInicialMs;
  late Resultado<T> ultimo;
  for (var intento = 0; intento < intentos; intento++) {
    ultimo = await bloque();
    final error = ultimo.errorONull;
    if (error == null || !error.esDeRed || intento == intentos - 1) return ultimo;
    await esperar(espera);
    espera *= 2;
  }
  return ultimo;
}
