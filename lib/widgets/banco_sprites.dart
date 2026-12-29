import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Sprites decodificados una sola vez para pintarlos directo en el lienzo.
/// Avisa a quien escucha cuando termina de cargar uno.
class BancoSprites extends ChangeNotifier {
  BancoSprites._();
  static final instancia = BancoSprites._();

  final _imagenes = <String, ui.Image?>{};

  /// Devuelve `null` mientras carga (la primera vez).
  ui.Image? obtener(String ruta) {
    if (!_imagenes.containsKey(ruta)) {
      _imagenes[ruta] = null;
      _cargar(ruta);
    }
    return _imagenes[ruta];
  }

  Future<void> _cargar(String ruta) async {
    try {
      final datos = await rootBundle.load(ruta);
      final codec = await ui.instantiateImageCodec(datos.buffer.asUint8List());
      _imagenes[ruta] = (await codec.getNextFrame()).image;
      notifyListeners();
    } catch (e) {
      debugPrint('No se pudo cargar $ruta: $e');
    }
  }
}
