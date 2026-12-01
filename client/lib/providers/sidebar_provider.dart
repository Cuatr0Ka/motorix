import 'package:flutter/foundation.dart';

/// Estado del menú lateral. En reposo se ve compacto (solo íconos); al pasar el mouse por encima se despliega y al
/// salir vuelve a su tamaño pequeño. El botón de menú lo puede dejar fijo (desplegado) y se conserva al navegar.
class SidebarProvider extends ChangeNotifier {
  bool _pinned = false;
  bool _hovering = false;

  /// Si la persona lo dejó fijo desplegado con el botón de menú.
  bool get pinned => _pinned;

  /// Si el menú se ve desplegado: fijo o con el mouse encima. [windowWidth] se conserva por compatibilidad.
  bool isExpanded([double? windowWidth]) => _pinned || _hovering;

  void setHovering(bool value) {
    if (_hovering == value) return;
    _hovering = value;
    notifyListeners();
  }

  void toggle([double? windowWidth]) {
    _pinned = !_pinned;
    notifyListeners();
  }
}
