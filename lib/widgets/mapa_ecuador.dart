import 'package:material_ui/material_ui.dart';

import 'pixel_sprite.dart';

enum Region {
  manabi('Manabí', 'Cascadas y riachuelos', Icons.water, abierta: true),
  sierra('Sierra', 'Montañas y volcanes', Icons.terrain),
  amazonia('Amazonía', 'Selva y ríos gigantes', Icons.forest);

  const Region(this.nombre, this.detalle, this.icono, {this.abierta = false});

  final String nombre;
  final String detalle;
  final IconData icono;
  final bool abierta;
}

/// Mapa simplificado del Ecuador continental con el héroe sobre Manabí.
class MapaEcuador extends StatelessWidget {
  const MapaEcuador({super.key, required this.contraste, required this.heroe});

  final bool contraste;
  final String heroe;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: _PintorMapa.anchoGrados / _PintorMapa.altoGrados,
      child: LayoutBuilder(
        builder: (context, espacio) {
          final manabi = _PintorMapa.punto(-80.1, -0.85, espacio.biggest);
          return Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _PintorMapa(contraste)),
                ),
              ),
              Positioned(
                left: manabi.dx - 28,
                top: manabi.dy - 28,
                child: PixelSprite(heroe, lado: 56),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _PintorMapa extends CustomPainter {
  const _PintorMapa(this.contraste);

  final bool contraste;

  static const _oeste = -81.3, _norte = 1.7;
  static const anchoGrados = 6.4, altoGrados = 7.0;

  /// Convierte longitud y latitud a píxeles.
  static Offset punto(double lon, double lat, Size s) => Offset(
    (lon - _oeste) / anchoGrados * s.width,
    (_norte - lat) / altoGrados * s.height,
  );

  // Coordenadas aproximadas (longitud, latitud).
  static const _contorno = [
    (-78.85, 1.43),
    (-79.6, 0.98),
    (-80.05, 0.8),
    (-80.05, 0.07),
    (-80.45, -0.6),
    (-80.75, -0.95),
    (-80.9, -1.1),
    (-80.75, -1.95),
    (-81.0, -2.2),
    (-80.4, -2.65),
    (-79.95, -2.35),
    (-79.75, -2.7),
    (-80.0, -3.2),
    (-80.25, -3.42),
    (-80.2, -3.95),
    (-80.4, -4.35),
    (-79.6, -4.45),
    (-79.1, -5.0),
    (-78.7, -4.6),
    (-78.35, -3.45),
    (-77.85, -3.0),
    (-76.6, -2.6),
    (-75.55, -1.55),
    (-75.2, -0.95),
    (-75.3, -0.1),
    (-76.3, 0.42),
    (-77.4, 0.4),
    (-77.7, 0.83),
  ];
  static const _sierra = [
    (-78.3, 1.6),
    (-78.9, 0.2),
    (-79.1, -1.0),
    (-79.0, -2.2),
    (-79.6, -3.4),
    (-79.9, -4.6),
    (-79.0, -5.2),
    (-78.8, -3.6),
    (-78.4, -2.6),
    (-78.1, -1.5),
    (-77.8, -0.3),
    (-77.2, 0.9),
  ];

  Path _trazo(List<(double, double)> puntos, Size s) =>
      Path()..addPolygon([for (final (x, y) in puntos) punto(x, y, s)], true);

  @override
  void paint(Canvas canvas, Size s) {
    final (costa, sierra, selva, tinta) = contraste
        ? (
            const Color(0xFF26356E),
            const Color(0xFF4F6FD0),
            const Color(0xFF141D42),
            const Color(0xFFFFD93B),
          )
        : (
            const Color(0xFFFFE9A8),
            const Color(0xFFD9B08C),
            const Color(0xFF7CC47A),
            const Color(0xFF231530),
          );
    final pais = _trazo(_contorno, s);
    final linea = Paint()
      ..color = tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.save();
    canvas.clipPath(pais);
    // De fondo la costa, a la derecha la selva y encima la franja andina.
    canvas.drawRect(Offset.zero & s, Paint()..color = costa);
    // La selva empieza justo en el borde oriental de la franja andina.
    canvas.drawPath(
      _trazo([..._sierra.skip(6), (-74, 0.9), (-74, -5.2)], s),
      Paint()..color = selva,
    );
    final franja = _trazo(_sierra, s);
    canvas.drawPath(franja, Paint()..color = sierra);
    canvas.drawPath(franja, linea..strokeWidth = 1.5);

    // Cada región tiene su textura para no depender del color.
    final u = s.width / 40;
    for (final (x, y) in [(-79.5, 0.4), (-79.6, -1.8), (-79.5, -0.6)]) {
      final o = punto(x, y, s);
      canvas.drawPath(
        Path()
          ..moveTo(o.dx - 2 * u, o.dy)
          ..quadraticBezierTo(o.dx - u, o.dy - 1.4 * u, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + u, o.dy + 1.4 * u, o.dx + 2 * u, o.dy),
        linea,
      );
    }
    for (final (x, y) in [
      (-78.3, 0.4),
      (-78.5, -0.7),
      (-78.7, -1.7),
      (-78.9, -2.8),
      (-79.3, -4.0),
    ]) {
      final o = punto(x, y, s);
      canvas.drawPath(
        Path()
          ..moveTo(o.dx - 1.7 * u, o.dy + 1.4 * u)
          ..lineTo(o.dx, o.dy - 1.6 * u)
          ..lineTo(o.dx + 1.7 * u, o.dy + 1.4 * u),
        linea,
      );
    }
    for (final (x, y) in [
      (-77.0, -0.3),
      (-76.0, -0.5),
      (-77.2, -1.4),
      (-76.2, -1.5),
      (-77.4, -2.4),
    ]) {
      final o = punto(x, y, s);
      canvas.drawCircle(o.translate(0, -u), 1.3 * u, linea);
      canvas.drawLine(o.translate(0, .3 * u), o.translate(0, 1.8 * u), linea);
    }
    canvas.restore();
    canvas.drawPath(
      pais,
      linea
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PintorMapa anterior) => anterior.contraste != contraste;
}
