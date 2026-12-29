import 'package:material_ui/material_ui.dart';

import '../modelos/mundo.dart';

/// Paisaje de cada región: playa, volcán nevado, selva o cueva. Se pinta una
/// sola vez, así que no gasta batería.
class Paisaje extends StatelessWidget {
  const Paisaje(
    this.region, {
    super.key,
    this.cueva = false,
    this.contraste = false,
  });

  final Region region;
  final bool cueva;
  final bool contraste;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _PintorPaisaje(region, cueva, contraste),
    ),
  );
}

class _PintorPaisaje extends CustomPainter {
  const _PintorPaisaje(this.region, this.cueva, this.contraste);

  final Region region;
  final bool cueva;
  final bool contraste;

  @override
  void paint(Canvas canvas, Size s) {
    // Todo se mide en alturas: funciona igual en una tira o en una viñeta.
    final h = s.height;
    final ancho = s.width / h;
    canvas
      ..save()
      ..clipRect(Offset.zero & s)
      ..scale(h);
    Paint color(int normal, int noche) =>
        Paint()..color = Color(contraste ? noche : normal);
    final trazo = Paint()
      ..color = contraste ? const Color(0xFF9CC9FF) : const Color(0x99231530)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .018
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    void forma(List<(double, double)> puntos, Paint relleno) {
      final f = Path()
        ..addPolygon([for (final (x, y) in puntos) Offset(x, y)], true);
      canvas
        ..drawPath(f, relleno)
        ..drawPath(f, trazo);
    }

    void fondo(Paint p) => canvas.drawRect(Rect.fromLTWH(0, 0, ancho, 1), p);
    void franja(double y, Paint p) =>
        canvas.drawRect(Rect.fromLTWH(0, y, ancho, 1 - y), p);
    void circulo(double x, double y, double r, Paint p) => canvas
      ..drawCircle(Offset(x, y), r, p)
      ..drawCircle(Offset(x, y), r, trazo);

    if (cueva) {
      fondo(color(0xFF4A4060, 0xFF0B1026));
      final piedra = color(0xFF2F2840, 0xFF26356E);
      final cristal = color(0xFF8FE0F0, 0xFFFFD93B);
      for (var i = 0; i * .42 < ancho; i++) {
        final x = i * .42;
        forma([(x, 0), (x + .36, 0), (x + .17, .3 + (i * 7 % 4) * .1)], piedra);
        if (i % 3 == 1) {
          forma([(x, 1), (x + .08, .62), (x + .16, 1)], cristal);
          forma([(x + .12, 1), (x + .2, .74), (x + .26, 1)], cristal);
        }
      }
      franja(.92, piedra);
    } else {
      fondo(color(0xFFBFE8F7, 0xFF0B1026));
      circulo(ancho * .14, .26, .13, color(0xFFFFD75A, 0xFFFFF1A8));
      switch (region) {
        case Region.costa:
          franja(.52, color(0xFF45B8D8, 0xFF2F6BDE));
          for (var x = .1; x < ancho; x += .5) {
            canvas.drawPath(
              Path()
                ..moveTo(x, .64)
                ..relativeQuadraticBezierTo(.06, -.06, .12, 0)
                ..relativeQuadraticBezierTo(.06, .06, .12, 0),
              trazo,
            );
          }
          // Barquito de pescadores.
          final b = ancho * .42;
          forma([
            (b - .17, .5),
            (b + .17, .5),
            (b + .1, .6),
            (b - .1, .6),
          ], color(0xFFD8322F, 0xFFFFD93B));
          forma([
            (b, .2),
            (b, .47),
            (b + .15, .47),
          ], color(0xFFFFFFFF, 0xFFFFFFFF));
          canvas.drawOval(
            Rect.fromLTRB(-.4, .74, ancho + .4, 1.5),
            color(0xFFF3DC9B, 0xFF26356E),
          );
          for (final f in [.27, .6, .74]) {
            _palmera(canvas, ancho * f, color, trazo);
          }
        case Region.sierra:
          final v = ancho * .45;
          forma([
            (v - .95, 1),
            (v - .16, .16),
            (v + .16, .16),
            (v + .95, 1),
          ], color(0xFF7E86A8, 0xFF26356E));
          forma([
            (v - .42, .44),
            (v - .16, .16),
            (v + .16, .16),
            (v + .42, .44),
            (v + .24, .38),
            (v + .1, .52),
            (v - .06, .4),
            (v - .22, .52),
          ], color(0xFFFFFFFF, 0xFFFFFFFF));
          for (final (f, r) in [(.08, .7), (.75, .85), (.98, .6)]) {
            final o = Rect.fromCircle(
              center: Offset(ancho * f, 1 + r * .45),
              radius: r,
            );
            canvas
              ..drawOval(o, color(0xFF8DAF5B, 0xFF1B2750))
              ..drawOval(o, trazo);
          }
          final paja = Paint()
            ..color = Color(contraste ? 0xFFFFD93B : 0xFFD9B34A)
            ..strokeWidth = .03
            ..strokeCap = StrokeCap.round;
          for (var x = .1; x < ancho; x += .37) {
            for (final d in const [-.07, 0.0, .07]) {
              canvas.drawLine(Offset(x, .98), Offset(x + d, .8), paja);
            }
          }
        case Region.amazonia:
          for (final (y, r, c, n) in const [
            (.5, .3, 0xFF9BD18B, 0xFF141D42),
            (.68, .27, 0xFF5CB063, 0xFF26356E),
          ]) {
            for (var x = y; x - y < ancho + r; x += r * 1.5) {
              canvas
                ..drawCircle(Offset(x - y, y), r, trazo)
                ..drawCircle(Offset(x - y, y), r - .01, color(c, n));
            }
            franja(y, color(c, n));
          }
          franja(.84, color(0xFF3F9C93, 0xFF2F6BDE)); // Río.
          for (final f in const [.3, .52, .72]) {
            final x = ancho * f;
            final tronco = Rect.fromLTWH(x - .04, .3, .08, .56);
            canvas
              ..drawRect(tronco, color(0xFF7A4E2D, 0xFFFFF1A8))
              ..drawRect(tronco, trazo);
            for (final (dx, dy) in const [(-.16, .3), (.16, .3), (0.0, .18)]) {
              circulo(x + dx, dy, .17, color(0xFF2F7D46, 0xFF4F6FD0));
            }
          }
      }
    }
    canvas.restore();
  }

  static void _palmera(
    Canvas canvas,
    double x,
    Paint Function(int, int) color,
    Paint trazo,
  ) {
    canvas.drawPath(
      Path()
        ..moveTo(x, .92)
        ..quadraticBezierTo(x + .02, .6, x + .1, .34),
      color(0xFF8A5A33, 0xFFFFF1A8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .06,
    );
    for (final a in const [-.2, .5, 2.6, 3.4, -1.0, -2.1]) {
      canvas
        ..save()
        ..translate(x + .1, .34)
        ..rotate(a);
      final hoja = Rect.fromLTWH(0, -.045, .27, .09);
      canvas
        ..drawOval(hoja, color(0xFF3E9A4B, 0xFF4F6FD0))
        ..drawOval(hoja, trazo)
        ..restore();
    }
    canvas.drawCircle(Offset(x + .1, .36), .035, color(0xFF6B4226, 0xFFFFD93B));
  }

  @override
  bool shouldRepaint(_PintorPaisaje a) =>
      a.region != region || a.cueva != cueva || a.contraste != contraste;
}
