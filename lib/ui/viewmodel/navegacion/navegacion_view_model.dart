import '../base_view_model.dart';

/// Pestaña activa de la barra inferior. Permite que otras pantallas (por ejemplo,
/// el detalle tras reservar) cambien de pestaña sin conocer el widget de navegación.
class NavegacionViewModel extends BaseViewModel {
  static const int explorar = 0;
  static const int mapa = 1;
  static const int favoritos = 2;
  static const int pedidos = 3;
  static const int comercio = 4;

  int _indice = explorar;

  int get indice => _indice;

  void irA(int indice) {
    if (indice == _indice) return;
    _indice = indice;
    notifyListeners();
  }
}
