import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../juego/busqueda.dart';
import 'formas_calor.dart';
import 'pixel_sprite.dart';

/// Tablero del minijuego. El terreno se pinta en un solo CustomPaint y solo
/// se redibuja al moverse: liviano para teléfonos de gama media.
class Tablero extends StatelessWidget {
  const Tablero({
    super.key,
    required this.juego,
    required this.contraste,
    required this.visionAnimal,
    required this.ondas,
    required this.onDireccion,
  });

  final Busqueda juego;
  final bool contraste;
  final bool visionAnimal;
  final bool ondas;
  final ValueChanged<Direccion> onDireccion;

  @override
  Widget build(BuildContext context) {
    final quieto = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label:
          'Tablero de ${juego.columnas} por ${juego.filas}. '
          '${juego.describir()}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: juego.columnas / juego.filas,
        child: LayoutBuilder(
          builder: (context, espacio) {
            final lado = espacio.maxWidth / juego.columnas;
            final centro = Offset(
              (juego.posicion.x + .5) * lado,
              (juego.posicion.y + .5) * lado,
            );
            return GestureDetector(
              // Tocar el tablero camina un paso hacia ese lado.
              onTapUp: (toque) {
                final d = toque.localPosition - centro;
                if (max(d.dx.abs(), d.dy.abs()) < lado / 2) return;
                onDireccion(
                  d.dx.abs() > d.dy.abs()
                      ? (d.dx > 0 ? Direccion.derecha : Direccion.izquierda)
                      : (d.dy > 0 ? Direccion.abajo : Direccion.arriba),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _PintorTablero(
                            juego: juego,
                            posicion: juego.posicion,
                            paleta: _Paleta.elegir(
                              cueva: juego.nivel.esCueva,
                              contraste: contraste,
                              vision: visionAnimal,
                            ),
                            aOscuras: juego.nivel.esCueva && !visionAnimal,
                          ),
                        ),
                      ),
                    ),
                    if (ondas)
                      Positioned.fill(
                        // Una expansión suave por paso; nunca parpadea.
                        child: TweenAnimationBuilder(
                          key: ValueKey(juego.posicion),
                          tween: Tween(begin: quieto ? 1.0 : 0.3, end: 1.0),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOut,
                          builder: (context, avance, _) => CustomPaint(
                            painter: _PintorOndas(
                              centro,
                              lado,
                              juego.calor.intensidad,
                              avance,
                            ),
                          ),
                        ),
                      ),
                    AnimatedPositioned(
                      duration: Duration(milliseconds: quieto ? 0 : 160),
                      left: juego.posicion.x * lado,
                      top: juego.posicion.y * lado,
                      child: PixelSprite(juego.heroe.sprite, lado: lado),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Paleta {
  const _Paleta(this.suelo, this.piedra, this.agua, this.puente, this.trazo);

  final Color suelo, piedra, agua, puente, trazo;

  static const dia = _Paleta(
    Color(0xFFA9DB8E),
    Color(0xFF8A8792),
    Color(0xFF4FB9DD),
    Color(0xFFC08A4E),
    Color(0xFF26402B),
  );
  static const cueva = _Paleta(
    Color(0xFF6B6078),
    Color(0xFF3A3346),
    Color(0xFF35568C),
    Color(0xFF94714C),
    Color(0xFF17121F),
  );

  /// Vista nocturna de Doki y el Gatito: azules y amarillos sobre fondo
  /// oscuro, como los dos tipos de cono que tienen perros y gatos.
  static const nocturna = _Paleta(
    Color(0xFF0B1026),
    Color(0xFFFFD93B),
    Color(0xFF2F6BDE),
    Color(0xFFFFF1A8),
    Color(0xFF9CC9FF),
  );

  static _Paleta elegir({
    required bool cueva,
    required bool contraste,
    required bool vision,
  }) => vision || contraste ? nocturna : (cueva ? _Paleta.cueva : dia);

  @override
  bool operator ==(Object other) => identical(this, other);
  @override
  int get hashCode => identityHashCode(this);
}

class _PintorTablero extends CustomPainter {
  const _PintorTablero({
    required this.juego,
    required this.posicion,
    required this.paleta,
    required this.aOscuras,
  });

  final Busqueda juego;
  final Casilla posicion;
  final _Paleta paleta;
  final bool aOscuras;

  @override
  void paint(Canvas canvas, Size s) {
    final l = s.width / juego.columnas;
    final linea = Paint()
      ..color = paleta.trazo
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, l * .04)
      ..strokeCap = StrokeCap.round;
    final cuadricula = Paint()
      ..color = paleta.trazo.withValues(alpha: .35)
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Offset.zero & s, Paint()..color = paleta.suelo);
    for (var y = 0; y < juego.filas; y++) {
      for (var x = 0; x < juego.columnas; x++) {
        final casilla = Casilla(x, y);
        final r = Rect.fromLTWH(x * l, y * l, l, l);
        final lejos = max((x - posicion.x).abs(), (y - posicion.y).abs()) > 1;
        if (aOscuras && lejos && !juego.visitadas.containsKey(casilla)) {
          canvas.drawRect(r, Paint()..color = const Color(0xFF05060F));
          continue;
        }
        canvas.drawRect(r, cuadricula);
        switch (juego.terrenoEn(casilla)) {
          case Terreno.camino:
            break;
          case Terreno.agua: // Fondo lleno con olas.
            canvas.drawRect(r, Paint()..color = paleta.agua);
            for (final f in [.3, .65]) {
              final o = r.topLeft + Offset(l * .15, l * f);
              canvas.drawPath(
                Path()
                  ..moveTo(o.dx, o.dy)
                  ..relativeQuadraticBezierTo(l * .17, -l * .15, l * .35, 0)
                  ..relativeQuadraticBezierTo(l * .17, l * .15, l * .35, 0),
                linea,
              );
            }
          case Terreno.piedra: // Bloque irregular con una grieta.
            final piedra = Path()
              ..addPolygon([
                for (final (px, py) in const [
                  (.1, .75),
                  (.18, .35),
                  (.45, .14),
                  (.78, .26),
                  (.92, .7),
                  (.75, .88),
                  (.25, .88),
                ])
                  r.topLeft + Offset(px * l, py * l),
              ], true);
            canvas.drawPath(piedra, Paint()..color = paleta.piedra);
            canvas.drawPath(piedra, linea);
            canvas.drawLine(
              r.topLeft + Offset(l * .45, l * .32),
              r.topLeft + Offset(l * .36, l * .6),
              Paint()
                ..color = const Color(0xFF17121F)
                ..strokeWidth = max(1.5, l * .04),
            );
          case Terreno.puente: // Tablones.
            canvas.drawRect(r, Paint()..color = paleta.agua);
            for (var i = 0; i < 4; i++) {
              final tabla = Rect.fromLTWH(
                r.left + l * (.03 + i * .245),
                r.top + l * .14,
                l * .2,
                l * .72,
              );
              canvas.drawRect(tabla, Paint()..color = paleta.puente);
              canvas.drawRect(tabla, linea);
            }
        }
        final pista = juego.visitadas[casilla];
        if (pista != null && casilla != posicion) {
          pintarForma(canvas, pista, r.center, l * .24);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PintorTablero a) =>
      a.juego != juego ||
      a.posicion != posicion ||
      a.paleta != paleta ||
      a.aOscuras != aOscuras;
}

/// Traduce la pista sonora a imagen: más anillos significa más cerca.
class _PintorOndas extends CustomPainter {
  const _PintorOndas(this.centro, this.lado, this.anillos, this.avance);

  final Offset centro;
  final double lado;
  final int anillos;
  final double avance;

  @override
  void paint(Canvas canvas, Size s) {
    for (var i = 1; i <= anillos; i++) {
      final radio = lado * (.45 + i * .28) * avance;
      for (final (color, grosor) in const [
        (Color(0xFF10142B), 5.0),
        (Color(0xFFFFFFFF), 2.5),
      ]) {
        canvas.drawCircle(
          centro,
          radio,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = grosor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PintorOndas a) =>
      a.avance != avance || a.centro != centro || a.anillos != anillos;
}
