import 'package:intl/intl.dart';

class Formato {
  Formato._();

  /// Convierte una fecha ISO 8601 del servidor a la hora local del teléfono.
  /// Si no se puede interpretar, devuelve el texto original.
  static String fechaLegible(String iso) {
    final fecha = DateTime.tryParse(iso);
    if (fecha == null) return iso;
    return DateFormat('dd MMM yyyy, HH:mm', 'es_PE').format(fecha.toLocal());
  }

  static String distancia(double metros) {
    if (metros < 1000) return '${metros.round()} m';
    return '${(metros / 1000).toStringAsFixed(1)} km';
  }
}
