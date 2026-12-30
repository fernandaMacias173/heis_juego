import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Teléfono Android o iOS, en la app o en el navegador. En computadora es
/// siempre falso, aunque la ventana sea pequeña: su diseño no cambia.
bool esMovil(BuildContext context) =>
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) &&
    MediaQuery.sizeOf(context).shortestSide < 600;

/// Teléfono acostado. El ancho mínimo evita confundirlo con uno vertical cuyo
/// navegador se encogió por el teclado.
bool esApaisado(BuildContext context) {
  final s = MediaQuery.sizeOf(context);
  return esMovil(context) && s.width > s.height && s.width >= 480;
}

/// Letra algo mayor en móvil. Si la persona ya la agrandó, se respeta.
TextScaler letraMovil(TextScaler actual) {
  final factor = actual.scale(16) / 16;
  return factor >= 1.3 ? actual : TextScaler.linear(min(1.3, factor * 1.12));
}

/// Reparte los hijos en filas de [columnas].
class EnColumnas extends StatelessWidget {
  const EnColumnas({super.key, required this.columnas, required this.children});

  final int columnas;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < children.length; i += columnas)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var c = 0; c < columnas; c++) ...[
              if (c > 0) const SizedBox(width: 10),
              Expanded(
                child: i + c < children.length
                    ? children[i + c]
                    : const SizedBox(),
              ),
            ],
          ],
        ),
    ],
  );
}
