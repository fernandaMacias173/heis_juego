import 'dart:async';
import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../estado/progreso.dart';
import '../juego/catalogo.dart';
import '../modelos/heroe.dart';
import '../tema/movil.dart';
import 'heroe_vestido.dart';
import 'tocable.dart';

/// Mapa vivo del Ecuador continental. La tierra se pinta una sola vez; olas,
/// nubes y camino van en otra capa liviana.
class MapaEcuador extends StatefulWidget {
  const MapaEcuador({
    super.key,
    required this.contraste,
    required this.heroe,
    required this.progreso,
    required this.zonaActual,
    required this.zonaElegida,
    required this.onZona,
  });

  final bool contraste;
  final Heroe heroe;
  final Progreso progreso;
  final int zonaActual;
  final int zonaElegida;
  final ValueChanged<int> onZona;

  @override
  State<MapaEcuador> createState() => _MapaEcuadorState();
}

class _MapaEcuadorState extends State<MapaEcuador>
    with SingleTickerProviderStateMixin {
  late final _tiempo = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );

  /// Zona cuyo animal está saludando.
  int? _saludo;
  Timer? _callar;

  final _nodos = [for (final _ in zonas) GlobalKey<TocableState>()];

  /// Los números están muy juntos y sus áreas se pisan: cada toque es para el
  /// número más cercano.
  void _tocarCerca(Offset toque, Size s) {
    double lejos(int z) => (_centro(z, s) - toque).distance;
    var cerca = 0;
    for (var z = 1; z < zonas.length; z++) {
      if (lejos(z) < lejos(cerca)) cerca = z;
    }
    if (lejos(cerca) <= 44) _nodos[cerca].currentState?.tocar();
  }

  void _tocarZona(int z) {
    setState(() => _saludo = z);
    _callar?.cancel();
    _callar = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _saludo = null);
    });
    widget.onZona(z);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _tiempo.stop();
    } else if (!_tiempo.isAnimating) {
      _tiempo.repeat();
    }
  }

  @override
  void dispose() {
    _callar?.cancel();
    _tiempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: AspectRatio(
      aspectRatio: _PintorMapa.anchoGrados / _PintorMapa.altoGrados,
      child: LayoutBuilder(
        builder: (context, espacio) {
          final s = espacio.biggest;
          final heroe = _centro(widget.zonaActual, s);
          return Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(painter: _PintorMapa(widget.contraste)),
              ),
              RepaintBoundary(
                child: CustomPaint(
                  painter: _PintorVida(
                    _tiempo,
                    widget.contraste,
                    widget.zonaActual,
                  ),
                ),
              ),
              for (var z = 0; z < zonas.length; z++) _nodo(context, z, s),
              Positioned(
                left: heroe.dx - 26,
                top: heroe.dy - 68,
                child: IgnorePointer(
                  child: HeroeVestido(widget.heroe, lado: 52),
                ),
              ),
              if (_saludo case final z?) _globo(z, s),
              // Única capa que recibe toques: nada puede tapar un número.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) => _tocarCerca(d.localPosition, s),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  static Offset _centro(int zona, Size s) =>
      _PintorMapa.punto(zonas[zona].lon, zonas[zona].lat, s);

  /// Saludo del animal, sin salirse del mapa.
  Widget _globo(int z, Size s) {
    final c = _centro(z, s);
    return Positioned(
      left: 4,
      right: 4,
      top: max(4, c.dy - 58),
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Align(
            alignment: Alignment((c.dx / s.width * 2 - 1).clamp(-1, 1), 0),
            child: Globito(zonas[z].animal.saludo),
          ),
        ),
      ),
    );
  }

  /// Botón redondo con el número de la zona y sus estrellas.
  Widget _nodo(BuildContext context, int z, Size s) {
    final colores = Theme.of(context).colorScheme;
    final c = _centro(z, s);
    final abierta = widget.progreso.abierto(z * refugiosPorZona);
    final elegida = z == widget.zonaElegida;
    final movil = esMovil(context);
    final lado = movil ? (s.width * .13).clamp(38.0, 46.0) : 40.0;
    var estrellas = 0;
    for (var i = 0; i < refugiosPorZona; i++) {
      estrellas += widget.progreso.estrellasDe(z * refugiosPorZona + i);
    }
    return Positioned(
      left: c.dx - 26,
      top: c.dy - lado / 2,
      width: 52,
      child: Semantics(
        button: true,
        selected: elegida,
        label:
            'Zona ${z + 1}, ${zonas[z].nombre}. '
            '${abierta ? '$estrellas de 9 estrellas' : 'Bloqueada'}',
        onTap: () => _tocarZona(z),
        excludeSemantics: true,
        child: Tocable(
          key: _nodos[z],
          onTap: () => _tocarZona(z),
          child: Column(
            children: [
              Container(
                width: lado,
                height: lado,
                margin: EdgeInsets.only(
                  bottom: movil && !abierta ? 50 - lado : 0,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: abierta ? colores.primary : colores.surfaceContainer,
                  border: Border.all(
                    color: elegida ? colores.onSurface : colores.outline,
                    width: elegida ? 4 : 2,
                  ),
                ),
                child: abierta
                    ? Text(
                        '${z + 1}',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: movil ? 21 : 18,
                          fontWeight: FontWeight.w900,
                          color: colores.onPrimary,
                        ),
                      )
                    : Icon(
                        Icons.lock,
                        size: movil ? 22 : 18,
                        color: colores.onSurface,
                      ),
              ),
              if (abierta)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: colores.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '★ $estrellas/9',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: movil ? 13 : 11,
                      fontWeight: FontWeight.w800,
                      color: colores.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Olas, camino punteado y nubes.
class _PintorVida extends CustomPainter {
  _PintorVida(this.tiempo, this.contraste, this.zonaActual)
    : super(repaint: tiempo);

  final Animation<double> tiempo;
  final bool contraste;
  final int zonaActual;
  List<PathMetric>? _tramos;

  @override
  void paint(Canvas canvas, Size s) {
    // Vueltas enteras por ciclo, para que al repetir no haya saltos.
    final t = tiempo.value * 2 * pi;
    final ola = Paint()
      ..color = contraste ? const Color(0xFF9CC9FF) : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;
    final u = s.width / 40;
    for (final (i, (x, y)) in const [
      (.05, .12),
      (.13, .2),
      (.03, .36),
      (.04, .72),
      (.12, .82),
      (.05, .92),
    ].indexed) {
      final o = Offset(
        x * s.width + sin(t * 10 + i) * u * .6,
        y * s.height + cos(t * 10 + i * 2) * u * .3,
      );
      canvas.drawPath(
        Path()
          ..moveTo(o.dx - 1.6 * u, o.dy)
          ..relativeQuadraticBezierTo(.8 * u, -u, 1.6 * u, 0)
          ..relativeQuadraticBezierTo(.8 * u, u, 1.6 * u, 0),
        ola,
      );
    }

    // Camino Costa -> Sierra -> Amazonía: sólido lo recorrido, puntos lo demás.
    _tramos ??= [for (var z = 0; z + 1 < zonas.length; z++) _tramo(z, s)];
    final recorrido = Paint()
      ..color = contraste ? const Color(0xFFFFD93B) : const Color(0xFF5E1A78)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final puntos = Paint()
      ..color = contraste ? Colors.white : const Color(0xFF231530);
    for (final (z, m) in _tramos!.indexed) {
      if (z < zonaActual) {
        canvas.drawPath(
          m.extractPath(0, m.length),
          recorrido..style = PaintingStyle.stroke,
        );
      } else {
        for (var d = 0.0; d < m.length; d += 9) {
          canvas.drawCircle(m.getTangentForOffset(d)!.position, 2, puntos);
        }
      }
    }

    final nube = Paint()
      ..color = (contraste ? const Color(0xFF9CC9FF) : Colors.white).withValues(
        alpha: contraste ? .22 : .6,
      );
    for (final (inicio, y, tam, vueltas) in const [
      (.1, .06, 1.0, 1),
      (.6, .74, 1.25, 1),
      (.85, .45, .8, 2),
    ]) {
      final x = ((inicio + tiempo.value * vueltas) % 1 * 1.5 - .25) * s.width;
      final o = Offset(x, y * s.height);
      canvas.drawPath(
        Path()
          ..addOval(Rect.fromCircle(center: o, radius: 1.7 * u * tam))
          ..addOval(
            Rect.fromCircle(
              center: o + Offset(2 * u * tam, .5 * u * tam),
              radius: 1.3 * u * tam,
            ),
          )
          ..addOval(
            Rect.fromCircle(
              center: o + Offset(-2 * u * tam, .5 * u * tam),
              radius: 1.2 * u * tam,
            ),
          ),
        nube,
      );
    }
  }

  static PathMetric _tramo(int z, Size s) {
    final a = _PintorMapa.punto(zonas[z].lon, zonas[z].lat, s);
    final b = _PintorMapa.punto(zonas[z + 1].lon, zonas[z + 1].lat, s);
    final medio =
        Offset.lerp(a, b, .5)! + Offset(b.dy - a.dy, a.dx - b.dx) * .12;
    return (Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(medio.dx, medio.dy, b.dx, b.dy))
        .computeMetrics()
        .first;
  }

  @override
  bool shouldRepaint(_PintorVida a) =>
      a.contraste != contraste || a.zonaActual != zonaActual;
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
    // El océano llena todo el fondo.
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..color = contraste ? const Color(0xFF0B1026) : const Color(0xFF7CCBE3),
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
    for (final (x, y) in const [(-79.4, 0.6), (-79.6, -1.2), (-79.4, -2.1)]) {
      final o = punto(x, y, s);
      canvas.drawPath(
        Path()
          ..moveTo(o.dx - 2 * u, o.dy)
          ..quadraticBezierTo(o.dx - u, o.dy - 1.4 * u, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + u, o.dy + 1.4 * u, o.dx + 2 * u, o.dy),
        linea,
      );
    }
    for (final (x, y) in const [
      (-78.45, -1.0),
      (-78.75, -2.6),
      (-79.1, -3.4),
      (-79.4, -4.2),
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
    for (final (x, y) in const [
      (-76.6, -0.1),
      (-75.7, -0.35),
      (-76.5, -1.5),
      (-75.9, -1.75),
      (-77.8, -2.6),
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
