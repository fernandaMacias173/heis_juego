import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../juego/busqueda.dart';

/// Cada nivel de calor tiene una forma propia: cuadrado, rombo, triángulo,
/// hexágono y estrella. El color solo refuerza. La escala va de azul a
/// amarillo/naranja, que se distingue con los daltonismos más comunes.
const _colores = [
  Color(0xFF2F6BDE),
  Color(0xFF8DBBFF),
  Color(0xFFFFFFFF),
  Color(0xFFFFD93B),
  Color(0xFFFF9A1F),
];

Color colorCalor(Calor calor) => _colores[calor.index];

Path _poligono(Offset c, double r, int lados, double giro) => Path()
  ..addPolygon([
    for (var i = 0; i < lados; i++)
      c + Offset.fromDirection(giro + 2 * pi * i / lados, r),
  ], true);

Path formaCalor(Calor calor, Offset c, double r) => switch (calor) {
  Calor.congelado =>
    Path()..addRect(Rect.fromCircle(center: c, radius: r * .75)),
  Calor.frio => _poligono(c, r, 4, -pi / 2),
  Calor.tibio => _poligono(c, r, 3, -pi / 2),
  Calor.caliente => _poligono(c, r, 6, 0),
  Calor.ardiendo =>
    Path()..addPolygon([
      for (var i = 0; i < 16; i++)
        c + Offset.fromDirection(pi * i / 8, i.isEven ? r * 1.1 : r * .6),
    ], true),
};

void pintarForma(Canvas canvas, Calor calor, Offset c, double r) {
  final forma = formaCalor(calor, c, r);
  canvas.drawPath(forma, Paint()..color = colorCalor(calor));
  canvas.drawPath(
    forma,
    Paint()
      ..color = const Color(0xFF10142B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, r * .16),
  );
}

/// Medidor con las cinco formas; la actual se ve grande y con su nombre.
class MedidorCalor extends StatelessWidget {
  const MedidorCalor(this.calor, {super.key});

  final Calor calor;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Pista: ${calor.texto}. Nivel ${calor.intensidad} de 5',
    excludeSemantics: true,
    child: Row(
      children: [
        Expanded(
          child: Text(
            calor.texto,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
        ),
        SizedBox(
          width: 200,
          height: 44,
          child: CustomPaint(
            painter: _PintorMedidor(
              calor,
              Theme.of(context).colorScheme.outline,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PintorMedidor extends CustomPainter {
  const _PintorMedidor(this.calor, this.apagado);

  final Calor calor;
  final Color apagado;

  @override
  void paint(Canvas canvas, Size s) {
    for (final nivel in Calor.values) {
      final centro = Offset(s.width * (nivel.index + .5) / 5, s.height / 2);
      if (nivel.index <= calor.index) {
        pintarForma(canvas, nivel, centro, nivel == calor ? 18 : 12);
      } else {
        canvas.drawPath(
          formaCalor(nivel, centro, 10),
          Paint()
            ..color = apagado
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PintorMedidor a) =>
      a.calor != calor || a.apagado != apagado;
}
