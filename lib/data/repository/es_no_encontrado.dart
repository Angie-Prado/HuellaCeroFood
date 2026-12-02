import '../../core/resultado/app_error.dart';

extension EsNoEncontrado on AppError {
  bool get esNoEncontrado => this is ErrorHttp && (this as ErrorHttp).status == 404;
}
