import 'app_error.dart';

/// Resultado de una operación: éxito con datos o fallo con un [AppError].
sealed class Resultado<T> {
  const Resultado();

  T? get datosONull => switch (this) {
        Exito<T>(:final datos) => datos,
        Fallo<T>() => null,
      };

  AppError? get errorONull => switch (this) {
        Exito<T>() => null,
        Fallo<T>(:final error) => error,
      };

  Resultado<R> map<R>(R Function(T datos) transformar) => switch (this) {
        Exito<T>(:final datos) => Exito<R>(transformar(datos)),
        Fallo<T>(:final error) => Fallo<R>(error),
      };
}

final class Exito<T> extends Resultado<T> {
  const Exito(this.datos);

  final T datos;
}

final class Fallo<T> extends Resultado<T> {
  const Fallo(this.error);

  final AppError error;
}
