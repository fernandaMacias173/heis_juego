import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../juego/partida.dart';
import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../modelos/tienda.dart';
import '../tema/paleta.dart';
import 'banco_sprites.dart';
import 'formas_calor.dart';

/// Tablero animado. Para ir ligero usa solo dos lienzos: el terreno, que se
/// repinta cuando cambia, y los actores (héroe, animal, peligro y efectos),
/// que se animan sin reconstruir ningún widget.
class Escena extends StatefulWidget {
  const Escena({
    super.key,
    required this.partida,
    required this.contraste,
    required this.visionAnimal,
    required this.ondas,
    required this.onDireccion,
    this.ropa = const {},
  });

  final Partida partida;
  final bool contraste;
  final bool visionAnimal;

  /// Muestra las pistas sonoras como anillos.
  final bool ondas;
  final ValueChanged<Direccion> onDireccion;

  /// Lo que lleva puesto el héroe.
  final Set<Prenda> ropa;

  @override
  State<Escena> createState() => EscenaState();
}

class EscenaState extends State<Escena> with SingleTickerProviderStateMixin {
  final _reloj = Stopwatch()..start();
  final _tiempo = ValueNotifier(0.0);
  final _efectos = <_Efecto>[];
  late final Ticker _ticker = createTicker(_cuadro);
  late var _heroe = _Actor(widget.partida.posicion);
  late var _animal = _Actor(
    widget.partida.animal?.posicion ?? widget.partida.posicion,
  );
  late var _pared = _Actor(Casilla(0, widget.partida.filaPared));
  Timer? _limpieza;

  /// Momento en que se rozó cada arbusto.
  final _rozados = <Casilla, double>{};
  bool _quieto = false;

  double get _ahora => _reloj.elapsedMicroseconds / 1e6;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _quieto = MediaQuery.disableAnimationsOf(context);
    if (_quieto) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _cuadro(Duration _) {
    // El vaivén en reposo se ve igual a 30 cuadros; a 60 solo en movimiento.
    final activo =
        _efectos.isNotEmpty ||
        _rozados.isNotEmpty ||
        _heroe.enMovimiento(_ahora) ||
        _animal.enMovimiento(_ahora) ||
        _pared.enMovimiento(_ahora);
    if (activo || _ahora - _tiempo.value > .03) _tiempo.value = _ahora;
  }

  @override
  void didUpdateWidget(Escena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partida != widget.partida) {
      final p = widget.partida;
      _heroe = _Actor(p.posicion);
      _animal = _Actor(p.animal?.posicion ?? p.posicion);
      _pared = _Actor(Casilla(0, p.filaPared));
      _efectos.clear();
      _rozados.clear();
    }
    sincronizar();
  }

  /// Lleva a los actores a donde dice la partida.
  void sincronizar() {
    final p = widget.partida;
    if (_heroe.meta != p.posicion) _rozarArbustos(p);
    _heroe.irA(p.posicion, _ahora, _quieto ? 0 : .22);
    final a = p.animal;
    if (a != null) _animal.irA(a.posicion, _ahora, _quieto ? 0 : .35);
    _pared.irA(Casilla(0, p.filaPared), _ahora, _quieto ? 0 : .9);
    _tiempo.value = _ahora;
  }

  /// Mueve los arbustos por los que pasa el héroe; al entrar en uno, además
  /// caen hojitas.
  void _rozarArbustos(Partida p) {
    for (final c in [
      p.posicion,
      for (final d in Direccion.values) d.desde(p.posicion),
    ]) {
      if (p.libre(c) && p.terrenoEn(c) == Terreno.arbusto && !_quieto) {
        _rozados[c] = _ahora;
      }
    }
    if (p.escondido) _agregar(_Tipo.hojas, p.posicion);
  }

  /// Muestra el efecto de un suceso. Nada parpadea: las formas se abren y se
  /// desvanecen una sola vez.
  void mostrar(Suceso s, {Casilla? desde}) {
    final tipo = switch (s.evento) {
      Evento.paso => widget.ondas ? _Tipo.ondaCalor : _Tipo.polvo,
      Evento.tesoro => _Tipo.tesoro,
      Evento.objeto => _Tipo.brillo,
      Evento.moneda => _Tipo.moneda,
      Evento.poder => _Tipo.poder,
      Evento.onda => _Tipo.onda,
      Evento.escudo || Evento.mareo => _Tipo.brillo,
      Evento.superEfectivo => _Tipo.fuerte,
      Evento.inmune => _Tipo.inmune,
      Evento.golpe => _Tipo.golpe,
      _ => null,
    };
    final globo = switch (s.evento) {
      Evento.tesoro ||
      Evento.objeto ||
      Evento.moneda ||
      Evento.superEfectivo => widget.partida.heroe.grito,
      Evento.golpe => '¡Ay!',
      Evento.alerta => '¡Uy!',
      Evento.rastroPerdido => '¡Fiu!',
      Evento.inmune => '¿Eh?',
      _ => null,
    };
    if (globo != null) {
      _efectos.removeWhere((e) => e.tipo == _Tipo.globo);
      _agregar(_Tipo.globo, widget.partida.posicion, globo);
    }
    final donde = desde ?? s.donde;
    if (tipo != null && donde != null) _agregar(tipo, donde);
  }

  void _agregar(_Tipo tipo, Casilla donde, [String texto = '']) {
    _efectos.add(
      _Efecto(
        tipo,
        donde,
        _ahora,
        plumas: widget.partida.heroe.tienePlumas,
        anillos: widget.partida.calor.intensidad,
        esHuevo: widget.partida.estrellas.isEven,
        texto: texto,
      ),
    );
    _tiempo.value = _ahora;
    if (_quieto) {
      // Sin animación el efecto queda fijo un momento y se retira.
      _limpieza?.cancel();
      _limpieza = Timer(const Duration(milliseconds: 900), () {
        _efectos.clear();
        _tiempo.value = _ahora;
      });
    }
  }

  @override
  void dispose() {
    _limpieza?.cancel();
    _ticker.dispose();
    _tiempo.dispose();
    super.dispose();
  }

  void _tocar(Offset punto, double lado) {
    final p = widget.partida.posicion;
    final d = punto - Offset((p.x + .5) * lado, (p.y + .5) * lado);
    if (max(d.dx.abs(), d.dy.abs()) < lado / 2) return;
    widget.onDireccion(
      d.dx.abs() > d.dy.abs()
          ? (d.dx > 0 ? Direccion.derecha : Direccion.izquierda)
          : (d.dy > 0 ? Direccion.abajo : Direccion.arriba),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.partida;
    final paleta = Paleta.elegir(
      p.zona.region,
      cueva: p.refugio.esCueva,
      contraste: widget.contraste || widget.visionAnimal,
    );
    return Semantics(
      label:
          'Tablero de ${p.columnas} columnas y ${p.filas} filas. '
          '${p.describir()}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: p.columnas / p.filas,
        child: LayoutBuilder(
          builder: (context, espacio) => GestureDetector(
            onTapUp: (t) =>
                _tocar(t.localPosition, espacio.maxWidth / p.columnas),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _PintorTerreno(
                        p,
                        p.version,
                        paleta,
                        aOscuras: p.refugio.esCueva && !widget.visionAnimal,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _PintorActores(this, paleta, _quieto),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Posición visual que se desliza entre casillas.
class _Actor {
  _Actor(Casilla c) : _desde = _aOffset(c), _hasta = _aOffset(c);

  Offset _desde;
  Offset _hasta;
  double _inicio = 0;
  double _duracion = 0;
  bool miraIzquierda = false;

  static Offset _aOffset(Casilla c) => Offset(c.x.toDouble(), c.y.toDouble());

  Casilla get meta => Casilla(_hasta.dx.round(), _hasta.dy.round());

  double _avance(double t) =>
      _duracion == 0 ? 1 : ((t - _inicio) / _duracion).clamp(0.0, 1.0);

  bool enMovimiento(double t) => _avance(t) < 1;

  void irA(Casilla c, double t, double duracion) {
    final meta = _aOffset(c);
    if (meta == _hasta) return;
    if (meta.dx != _hasta.dx) miraIzquierda = meta.dx < _hasta.dx;
    _desde = posicion(t);
    _hasta = meta;
    _inicio = t;
    _duracion = duracion;
  }

  Offset posicion(double t) =>
      Offset.lerp(_desde, _hasta, Curves.easeInOut.transform(_avance(t)))!;

  /// Altura del saltito: una parábola de 0 a 1 y de vuelta a 0.
  double salto(double t) {
    final a = _avance(t);
    return 4 * a * (1 - a);
  }
}

enum _Tipo {
  polvo,
  ondaCalor,
  tesoro,
  brillo,
  fuerte,
  inmune,
  poder,
  onda,
  golpe,
  moneda,
  hojas,
  globo,
}

class _Efecto {
  _Efecto(
    this.tipo,
    this.donde,
    this.inicio, {
    required this.plumas,
    required this.anillos,
    required this.esHuevo,
    required this.texto,
  });

  final _Tipo tipo;
  final Casilla donde;
  final double inicio;
  final bool plumas;
  final int anillos;
  final bool esHuevo;
  final String texto;

  /// Se pinta por delante del héroe.
  bool get encima => switch (tipo) {
    _Tipo.tesoro || _Tipo.moneda || _Tipo.hojas || _Tipo.globo => true,
    _ => false,
  };

  double get duracion => switch (tipo) {
    _Tipo.polvo => .45,
    _Tipo.tesoro || _Tipo.globo => 1.2,
    _Tipo.moneda || _Tipo.hojas => .9,
    _ => .75,
  };
}

const _tinta = Color(0xFF10142B);

/// Suelo, obstáculos, agua, pistas y puerta.
class _PintorTerreno extends CustomPainter {
  _PintorTerreno(this.p, this.version, this.paleta, {required this.aOscuras});

  final Partida p;
  final int version;
  final Paleta paleta;
  final bool aOscuras;

  @override
  void paint(Canvas canvas, Size s) {
    final l = s.width / p.columnas;
    final linea = Paint()
      ..color = paleta.trazo
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, l * .04)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final cuadricula = Paint()
      ..color = paleta.trazo.withValues(alpha: .22)
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Offset.zero & s, Paint()..color = paleta.suelo);
    for (var y = 0; y < p.filas; y++) {
      for (var x = 0; x < p.columnas; x++) {
        final c = Casilla(x, y);
        final r = Rect.fromLTWH(x * l, y * l, l, l);
        // La puerta siempre se ve, para saber hacia dónde ir.
        if (aOscuras && !p.vistas.contains(c) && c != p.puerta) {
          canvas.drawRect(
            r.inflate(.5),
            Paint()..color = const Color(0xFF05060F),
          );
          continue;
        }
        canvas.drawRect(r, cuadricula);
        switch (p.terrenoEn(c)) {
          case Terreno.arbusto:
            break; // Los pinta la capa animada, porque se mueven.
          case Terreno.camino:
            _detalle(canvas, r, x * 7 + y * 13);
          case Terreno.agua:
            canvas.drawRect(r, Paint()..color = paleta.agua);
            for (final f in const [.3, .68]) {
              canvas.drawPath(
                Path()
                  ..moveTo(r.left + l * .15, r.top + l * f)
                  ..relativeQuadraticBezierTo(l * .17, -l * .15, l * .35, 0)
                  ..relativeQuadraticBezierTo(l * .17, l * .15, l * .35, 0),
                linea,
              );
            }
          case Terreno.obstaculo:
            _obstaculo(canvas, r, linea);
          case Terreno.puente:
            canvas.drawRect(r, Paint()..color = paleta.agua);
            for (var i = 0; i < 4; i++) {
              final tabla = Rect.fromLTWH(
                r.left + l * .1,
                r.top + l * (.03 + i * .245),
                l * .8,
                l * .2,
              );
              canvas.drawRect(tabla, Paint()..color = paleta.puente);
              canvas.drawRect(tabla, linea);
            }
        }
        if (c == p.puerta) _puerta(canvas, r);
        final pista = p.visitadas[c];
        if (pista != null &&
            c != p.puerta &&
            p.terrenoEn(c) != Terreno.arbusto) {
          pintarForma(canvas, pista, r.center, l * .2);
        }
      }
    }
  }

  /// Pequeñas marcas en el suelo, en las casillas que tocan.
  void _detalle(Canvas canvas, Rect r, int semilla) {
    if (semilla % 3 != 0) return;
    final l = r.width;
    final o = r.topLeft + Offset(l * (.2 + semilla % 5 * .12), l * .7);
    // Cada tanto, algo propio de la región: concha, florcita o helecho.
    if (semilla % 2 == 0 && !p.refugio.esCueva) {
      final tono = Paint()..color = paleta.espuma.withValues(alpha: .85);
      final borde = Paint()
        ..color = paleta.trazo.withValues(alpha: .4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1, l * .025);
      switch (p.zona.region) {
        case Region.costa:
          final concha = Rect.fromCircle(center: o, radius: l * .09);
          canvas
            ..drawArc(concha, pi, pi, true, tono)
            ..drawArc(concha, pi, pi, true, borde);
        case Region.sierra:
          for (var i = 0; i < 5; i++) {
            canvas.drawCircle(
              o + Offset.fromDirection(2 * pi * i / 5, l * .055),
              l * .035,
              Paint()..color = const Color(0xFFFFF3C4),
            );
          }
          canvas.drawCircle(o, l * .035, borde);
        case Region.amazonia:
          canvas.drawLine(o, o - Offset(0, l * .2), borde);
          for (final y in const [.05, .11, .17]) {
            canvas
              ..drawLine(
                o - Offset(0, l * y),
                o - Offset(l * .08, l * (y + .04)),
                borde,
              )
              ..drawLine(
                o - Offset(0, l * y),
                o - Offset(-l * .08, l * (y + .04)),
                borde,
              );
          }
      }
      return;
    }
    final pincel = Paint()
      ..color = paleta.trazo.withValues(alpha: .3)
      ..strokeWidth = max(1, l * .035)
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(o, o + Offset(-l * .05, -l * .12), pincel)
      ..drawLine(o, o + Offset(l * .05, -l * .14), pincel);
  }

  /// La forma cambia según la región: roca, montaña nevada o árbol.
  void _obstaculo(Canvas canvas, Rect r, Paint linea) {
    final l = r.width;
    Path figura(List<(double, double)> puntos) => Path()
      ..addPolygon([
        for (final (x, y) in puntos) r.topLeft + Offset(x * l, y * l),
      ], true);
    final relleno = Paint()..color = paleta.obstaculo;

    if (p.refugio.esCueva || p.zona.region == Region.costa) {
      final roca = figura(const [
        (.1, .75),
        (.18, .35),
        (.45, .14),
        (.78, .26),
        (.92, .7),
        (.75, .88),
        (.25, .88),
      ]);
      canvas
        ..drawPath(roca, relleno)
        ..drawPath(roca, linea)
        ..drawLine(
          r.topLeft + Offset(l * .45, l * .32),
          r.topLeft + Offset(l * .36, l * .6),
          Paint()
            ..color = const Color(0xFF17121F)
            ..strokeWidth = max(1.5, l * .04),
        );
    } else if (p.zona.region == Region.sierra) {
      final monte = figura(const [(.06, .88), (.48, .1), (.94, .88)]);
      canvas
        ..drawPath(monte, relleno)
        ..drawPath(
          figura(const [
            (.31, .42),
            (.48, .1),
            (.67, .42),
            (.57, .36),
            (.48, .48),
            (.4, .36),
          ]),
          Paint()..color = Colors.white,
        )
        ..drawPath(monte, linea);
    } else {
      final tronco = Rect.fromLTWH(
        r.left + l * .42,
        r.top + l * .55,
        l * .16,
        l * .35,
      );
      canvas
        ..drawRect(tronco, Paint()..color = const Color(0xFF6B4226))
        ..drawRect(tronco, linea);
      for (final (x, y, radio) in const [
        (.3, .48, .22),
        (.7, .48, .22),
        (.5, .32, .26),
      ]) {
        final centro = r.topLeft + Offset(x * l, y * l);
        canvas
          ..drawCircle(centro, radio * l, linea)
          ..drawCircle(centro, radio * l * .95, relleno);
      }
    }
  }

  /// Arco con una flecha: abierta (amarilla) si ya hay una estrella.
  void _puerta(Canvas canvas, Rect r) {
    final l = r.width;
    final abierta = p.estrellas > 0;
    final arco = Path()
      ..moveTo(r.left + l * .14, r.bottom - l * .04)
      ..lineTo(r.left + l * .14, r.top + l * .42)
      ..arcToPoint(
        Offset(r.right - l * .14, r.top + l * .42),
        radius: Radius.circular(l * .36),
      )
      ..lineTo(r.right - l * .14, r.bottom - l * .04)
      ..close();
    canvas
      ..drawPath(
        arco,
        Paint()
          ..color = abierta ? const Color(0xFFFFD93B) : const Color(0xFF6D5B7B),
      )
      ..drawPath(
        arco,
        Paint()
          ..color = _tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = l * .07,
      );
    final signo = Paint()
      ..color = abierta ? _tinta : Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * .08
      ..strokeCap = StrokeCap.round;
    final c = r.center + Offset(0, l * .08);
    if (abierta) {
      canvas
        ..drawLine(c + Offset(0, l * .2), c - Offset(0, l * .18), signo)
        ..drawLine(
          c - Offset(0, l * .18),
          c + Offset(-l * .13, -l * .03),
          signo,
        )
        ..drawLine(
          c - Offset(0, l * .18),
          c + Offset(l * .13, -l * .03),
          signo,
        );
    } else {
      canvas // Candado.
        ..drawRect(
          Rect.fromCenter(
            center: c + Offset(0, l * .08),
            width: l * .3,
            height: l * .2,
          ),
          Paint()..color = Colors.white,
        )
        ..drawArc(
          Rect.fromCenter(center: c, width: l * .2, height: l * .26),
          pi,
          pi,
          false,
          signo..strokeWidth = l * .06,
        );
    }
  }

  @override
  bool shouldRepaint(_PintorTerreno a) =>
      a.p != p ||
      a.version != version ||
      a.paleta != paleta ||
      a.aOscuras != aOscuras;
}

/// Mata baja de tres copas, sin tronco, para no confundirla con un árbol. Con
/// [soloFrente] pinta la mitad de abajo, que tapa al héroe escondido.
void _arbusto(Canvas canvas, Rect r, Paleta paleta, {bool soloFrente = false}) {
  final l = r.width;
  Offset en(double x, double y) => r.topLeft + Offset(x * l, y * l);
  final copas = [
    if (!soloFrente) (en(.5, .42), .27),
    (en(.27, .66), .23),
    (en(.73, .66), .23),
    (en(.5, .72), .22),
  ];
  final borde = Paint()..color = paleta.trazo;
  final hoja = Paint()..color = paleta.arbusto;
  for (final (c, radio) in copas) {
    canvas.drawCircle(c, (radio + .035) * l, borde);
  }
  for (final (c, radio) in copas) {
    canvas.drawCircle(c, radio * l, hoja);
  }
  final hojita = Paint()
    ..color = paleta.trazo
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.2, l * .035)
    ..strokeCap = StrokeCap.round;
  for (final (x, y) in const [(.25, .64), (.5, .74), (.74, .64)]) {
    canvas
      ..drawLine(en(x, y), en(x - .06, y - .07), hojita)
      ..drawLine(en(x, y), en(x + .06, y - .07), hojita);
  }
}

/// Todo lo que se mueve.
class _PintorActores extends CustomPainter {
  _PintorActores(this.escena, this.paleta, this.quieto)
    : super(
        repaint: Listenable.merge([escena._tiempo, BancoSprites.instancia]),
      );

  final EscenaState escena;
  final Paleta paleta;
  final bool quieto;

  @override
  void paint(Canvas canvas, Size s) {
    final p = escena.widget.partida;
    final t = escena._ahora;
    final l = s.width / p.columnas;

    _pintarArbustos(canvas, p, t, l);
    _pintarPeligro(canvas, s, p, t, l);

    escena._efectos.removeWhere((e) => !quieto && t - e.inicio > e.duracion);
    for (final e in escena._efectos) {
      if (!e.encima) _efecto(canvas, e, t, l);
    }

    final a = p.animal;
    if (a != null && _seVe(p, a.posicion)) {
      final pos = escena._animal.posicion(t);
      _sprite(
        canvas,
        p.zona.animal.sprite,
        pos,
        l,
        t: t + .7,
        salto: escena._animal.salto(t) * .18,
        izquierda: escena._animal.miraIzquierda,
        giro: a.mareado ? .22 : 0,
      );
      final cabeza = Offset((pos.dx + .5) * l, pos.dy * l + l * .06);
      if (a.mareado) {
        _estrellitas(canvas, cabeza, t, l);
      } else if (a.persiguiendo) {
        _alerta(canvas, cabeza, l);
      } else if (a.buscando) {
        _duda(canvas, cabeza, l);
      }
    }

    final pos = escena._heroe.posicion(t);
    _sprite(
      canvas,
      p.heroe.sprite,
      pos,
      l,
      t: t,
      salto: escena._heroe.salto(t) * .38,
      izquierda: escena._heroe.miraIzquierda,
      // Tras un golpe se ve translúcido, sin parpadear.
      opacidad: p.protegido ? .55 : 1,
      ropa: escena.widget.ropa,
    );
    if (p.escondido && !escena._heroe.enMovimiento(t)) {
      _arbusto(
        canvas,
        Rect.fromLTWH(p.posicion.x * l, p.posicion.y * l, l, l),
        paleta,
        soloFrente: true,
      );
    }
    if (p.escudo) {
      canvas.drawCircle(
        Offset((pos.dx + .5) * l, (pos.dy + .5) * l),
        l * .56,
        Paint()
          ..color = const Color(0xFFB45CD6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = l * .08,
      );
    }

    for (final e in escena._efectos) {
      if (e.encima) _efecto(canvas, e, t, l);
    }
  }

  /// Arbustos y, encima, lo que marcó el huesito.
  void _pintarArbustos(Canvas canvas, Partida p, double t, double l) {
    const duracion = .7;
    escena._rozados.removeWhere((_, inicio) => t - inicio > duracion);
    final aOscuras = p.refugio.esCueva && !escena.widget.visionAnimal;
    for (var y = 0; y < p.filas; y++) {
      for (var x = 0; x < p.columnas; x++) {
        final c = Casilla(x, y);
        if (p.terrenoEn(c) != Terreno.arbusto) continue;
        if (aOscuras && !p.vistas.contains(c)) continue;
        final r = Rect.fromLTWH(x * l, y * l, l, l);
        final inicio = escena._rozados[c];
        canvas.save();
        if (inicio != null) {
          // Dos vaivenes suaves con la base quieta.
          final a = (t - inicio) / duracion;
          canvas
            ..translate(r.center.dx, r.bottom)
            ..skew(sin(a * 4 * pi) * .16 * (1 - a), 0)
            ..translate(-r.center.dx, -r.bottom);
        }
        _arbusto(canvas, r, paleta);
        canvas.restore();
        final pista = p.visitadas[c];
        if (pista != null) pintarForma(canvas, pista, r.center, l * .2);
      }
    }
    for (final c in p.marcadas) {
      final centro = Offset((c.x + .5) * l, (c.y + .5) * l);
      canvas
        ..drawCircle(
          centro,
          l * .4,
          Paint()..color = Colors.white.withValues(alpha: .85),
        )
        ..drawCircle(
          centro,
          l * .4,
          Paint()
            ..color = _tinta
            ..style = PaintingStyle.stroke
            ..strokeWidth = l * .05,
        );
      final ruta = p.tesoros.contains(c)
          ? Sprites.huevo
          : p.monedas.contains(c)
          ? spriteMoneda
          : p.objetos[c]?.sprite ?? p.especial.sprite;
      final imagen = BancoSprites.instancia.obtener(ruta);
      if (imagen != null) {
        _imagen(
          canvas,
          imagen,
          Rect.fromCircle(center: centro, radius: l * .28),
        );
      }
    }
  }

  static void _imagen(
    Canvas canvas,
    ui.Image imagen,
    Rect destino, [
    Paint? p,
  ]) => canvas.drawImageRect(
    imagen,
    Rect.fromLTWH(0, 0, imagen.width.toDouble(), imagen.height.toDouble()),
    destino,
    p ?? (Paint()..filterQuality = FilterQuality.none),
  );

  /// En la cueva oscura el animal solo se ve cerca, salvo con visión animal.
  bool _seVe(Partida p, Casilla c) =>
      !p.refugio.esCueva ||
      escena.widget.visionAnimal ||
      max((c.x - p.posicion.x).abs(), (c.y - p.posicion.y).abs()) <= 2;

  void _sprite(
    Canvas canvas,
    String ruta,
    Offset pos,
    double l, {
    required double t,
    double salto = 0,
    bool izquierda = false,
    double giro = 0,
    double opacidad = 1,
    Set<Prenda> ropa = const {},
  }) {
    final base = Offset((pos.dx + .5) * l, (pos.dy + .97) * l);
    if (salto > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: base, width: l * .5, height: l * .12),
        Paint()..color = _tinta.withValues(alpha: .3),
      );
    }
    final imagen = BancoSprites.instancia.obtener(ruta);
    if (imagen == null) return;
    final respiro = quieto ? 0.0 : sin(t * 2 * pi / 1.8) * .035;
    canvas
      ..save()
      ..translate(base.dx, base.dy - salto * l)
      ..rotate(giro)
      ..scale((izquierda ? -1 : 1) * (1 - respiro / 2), 1 + respiro);
    final pincel = Paint()
      ..filterQuality = FilterQuality.none
      ..color = Colors.black.withValues(alpha: opacidad);
    final marco = Rect.fromLTWH(-l * .47, -l * .94, l * .94, l * .94);
    _imagen(canvas, imagen, marco, pincel);
    final u = marco.width / 48;
    for (final prenda in ropa) {
      final tela = BancoSprites.instancia.obtener(prenda.sprite);
      if (tela == null) continue;
      final (x, y, tam) = prenda.lugar(escena.widget.partida.heroe);
      _imagen(
        canvas,
        tela,
        Rect.fromLTWH(marco.left + x * u, marco.top + y * u, tam * u, tam * u),
        pincel,
      );
    }
    canvas.restore();
  }

  void _pintarPeligro(Canvas canvas, Size s, Partida p, double t, double l) {
    if (!p.reglas.pared) return;
    if (p.peligroInminente && p.filaPared > 0) {
      // Aviso fijo: franjas diagonales en la fila que se va a cubrir.
      final fila = Rect.fromLTWH(0, (p.filaPared - 1) * l, s.width, l);
      canvas
        ..save()
        ..clipRect(fila);
      final franja = Paint()
        ..color = paleta.peligro.withValues(alpha: .6)
        ..strokeWidth = l * .16;
      for (var x = -l; x < s.width; x += l * .5) {
        canvas.drawLine(
          Offset(x, fila.bottom),
          Offset(x + l, fila.top),
          franja,
        );
      }
      canvas
        ..restore()
        ..drawRect(
          fila.deflate(1.5),
          Paint()
            ..color = _tinta
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
    }

    final borde = escena._pared.posicion(t).dy * l;
    if (borde >= s.height) return;
    final vaiven = quieto ? 0.0 : t;
    final region = p.zona.region;
    final cuerpo = Path()..moveTo(0, s.height);
    const tramos = 28;
    for (var i = 0; i <= tramos; i++) {
      final x = s.width * i / tramos;
      final alto = switch (region) {
        Region.costa => sin(i * .9 + vaiven * 1.6) * .08,
        Region.sierra => -(sin(i * 1.35 + vaiven * .5).abs()) * .2,
        Region.amazonia => sin(i * .5 + vaiven * .8) * .05,
      };
      cuerpo.lineTo(x, borde + (alto + .08) * l);
    }
    cuerpo
      ..lineTo(s.width, s.height)
      ..close();
    canvas
      ..drawPath(cuerpo, Paint()..color = paleta.peligro.withValues(alpha: .93))
      ..drawPath(
        cuerpo,
        Paint()
          ..color = paleta.espuma
          ..style = PaintingStyle.stroke
          ..strokeWidth = l * .08,
      )
      ..save()
      ..clipPath(cuerpo);
    // Textura propia: olas, bolas de nieve o gotas.
    final marca = Paint()
      ..color = paleta.espuma.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * .05
      ..strokeCap = StrokeCap.round;
    for (var y = borde + l * .55; y < s.height; y += l * .55) {
      for (var i = 0; i < 9; i++) {
        final x =
            (i + (((y - borde) / l * 2).floor().isEven ? .5 : 0)) * s.width / 8;
        final o = Offset(x, y);
        switch (region) {
          case Region.costa:
            canvas.drawArc(
              Rect.fromCircle(center: o, radius: l * .16),
              pi,
              pi,
              false,
              marca,
            );
          case Region.sierra:
            canvas.drawCircle(o, l * .13, marca);
          case Region.amazonia:
            canvas.drawLine(o, o + Offset(-l * .08, l * .24), marca);
        }
      }
    }
    canvas.restore();
  }

  void _efecto(Canvas canvas, _Efecto e, double t, double l) {
    final a = quieto ? .5 : ((t - e.inicio) / e.duracion).clamp(0.0, 1.0);
    final centro = Offset((e.donde.x + .5) * l, (e.donde.y + .5) * l);
    final fuerza = quieto ? 1.0 : 1 - a * a;

    void anillo(double radio, Color color, [double grosor = .07]) {
      for (final (c, g) in [(_tinta, grosor * 1.9), (color, grosor)]) {
        canvas.drawCircle(
          centro,
          radio,
          Paint()
            ..color = c.withValues(alpha: fuerza)
            ..style = PaintingStyle.stroke
            ..strokeWidth = g * l,
        );
      }
    }

    void rayos(int cantidad, double dentro, double fuera, Color color) {
      for (var i = 0; i < cantidad; i++) {
        final dir = Offset.fromDirection(2 * pi * i / cantidad);
        for (final (c, g) in [(_tinta, .13), (color, .07)]) {
          canvas.drawLine(
            centro + dir * dentro * l,
            centro + dir * fuera * l,
            Paint()
              ..color = c.withValues(alpha: fuerza)
              ..strokeWidth = g * l
              ..strokeCap = StrokeCap.round,
          );
        }
      }
    }

    switch (e.tipo) {
      case _Tipo.polvo:
        for (var i = 0; i < 5; i++) {
          final dir = Offset.fromDirection(pi + pi * i / 4, l * .42 * a);
          final o = centro + Offset(0, l * .38) + dir;
          final color = (e.plumas ? Colors.white : const Color(0xFFE8DCC0))
              .withValues(alpha: fuerza * .9);
          if (e.plumas) {
            canvas
              ..save()
              ..translate(o.dx, o.dy)
              ..rotate(i + a * 2)
              ..drawOval(
                Rect.fromCenter(
                  center: Offset.zero,
                  width: l * .2,
                  height: l * .08,
                ),
                Paint()..color = color,
              )
              ..restore();
          } else {
            canvas.drawCircle(o, l * (.05 + .06 * a), Paint()..color = color);
          }
        }
      case _Tipo.ondaCalor: // Más anillos significa más cerca.
        for (var i = 1; i <= e.anillos; i++) {
          anillo(l * (.4 + i * .28) * (.4 + .6 * a), Colors.white, .045);
        }
      case _Tipo.brillo:
        rayos(8, .35 + .25 * a, .5 + .4 * a, const Color(0xFFFFD93B));
      case _Tipo.fuerte:
        anillo(l * (.4 + .5 * a), const Color(0xFFFFD93B));
        rayos(12, .5 + .3 * a, .8 + .6 * a, const Color(0xFFFF9A1F));
      case _Tipo.inmune: // Un círculo tachado, quieto.
        anillo(l * .55, Colors.white);
        for (final (c, g) in [(_tinta, .13), (Colors.white, .07)]) {
          canvas.drawLine(
            centro + Offset(-l * .38, l * .38),
            centro + Offset(l * .38, -l * .38),
            Paint()
              ..color = c.withValues(alpha: fuerza)
              ..strokeWidth = g * l,
          );
        }
      case _Tipo.poder:
        anillo(l * (.3 + .8 * a), const Color(0xFF7FE3F5));
        rayos(6, .3 + .5 * a, .5 + .7 * a, const Color(0xFFB45CD6));
      case _Tipo.onda:
        for (final r in const [1.0, 2.0, 3.0]) {
          anillo(l * r * (.3 + .7 * a), const Color(0xFF7FE3F5), .1);
        }
      case _Tipo.golpe:
        rayos(5, .25 + .2 * a, .45 + .25 * a, const Color(0xFFFF9A1F));
      case _Tipo.moneda:
        _sprite(
          canvas,
          spriteMoneda,
          Offset(e.donde.x.toDouble(), e.donde.y - .9 * sin(a * pi / 2)),
          l,
          t: 0,
          opacidad: quieto ? 1 : min(1, (1 - a) * 3),
        );
      case _Tipo.hojas:
        for (var i = 0; i < 6; i++) {
          final o =
              centro +
              Offset(
                (i - 2.5) * l * (.14 + .1 * a),
                l * (-.35 + (i.isEven ? .1 : 0) + .7 * a),
              );
          canvas
            ..save()
            ..translate(o.dx, o.dy)
            ..rotate(i + a * 3);
          final hoja = Rect.fromCenter(
            center: Offset.zero,
            width: l * .2,
            height: l * .1,
          );
          canvas
            ..drawOval(
              hoja,
              Paint()..color = paleta.arbusto.withValues(alpha: fuerza),
            )
            ..drawOval(
              hoja,
              Paint()
                ..color = paleta.trazo.withValues(alpha: fuerza)
                ..style = PaintingStyle.stroke
                ..strokeWidth = l * .025,
            )
            ..restore();
        }
      case _Tipo.globo:
        _globo(canvas, e.texto, t, l);
      case _Tipo.tesoro:
        rayos(10, .5 + .3 * a, .7 + .5 * a, const Color(0xFFFFD93B));
        _sprite(
          canvas,
          e.esHuevo ? Sprites.huevo : Sprites.pollito,
          Offset(e.donde.x.toDouble(), e.donde.y - .9 * sin(a * pi / 2)),
          l,
          t: t,
          opacidad: quieto ? 1 : min(1, (1 - a) * 3),
        );
    }
  }

  /// Globito con la reacción del héroe, siempre dentro del tablero.
  void _globo(Canvas canvas, String texto, double t, double l) {
    final letras = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(
          color: _tinta,
          fontSize: l * .28,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pos = escena._heroe.posicion(t);
    final ancho = letras.width + l * .3, alto = letras.height + l * .12;
    final p = escena.widget.partida;
    final x = ((pos.dx + .5) * l - ancho / 2)
        .clamp(2.0, max(2.0, p.columnas * l - ancho - 2))
        .toDouble();
    // Va por debajo, para no tapar la moneda o el huevo que sube; en la última
    // fila no cabe y sale por arriba.
    final y = pos.dy < p.filas - 1.2
        ? (pos.dy + 1.03) * l
        : pos.dy * l - alto * 1.05;
    final marco = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, ancho, alto),
      Radius.circular(l * .16),
    );
    canvas
      ..drawRRect(marco, Paint()..color = Colors.white)
      ..drawRRect(
        marco,
        Paint()
          ..color = _tinta
          ..style = PaintingStyle.stroke
          ..strokeWidth = l * .04,
      );
    letras
      ..paint(canvas, Offset(x + l * .15, y + l * .06))
      ..dispose();
  }

  /// Tres estrellas que giran despacio sobre el animal mareado.
  void _estrellitas(Canvas canvas, Offset cabeza, double t, double l) {
    for (var i = 0; i < 3; i++) {
      final angulo = 2 * pi * i / 3 + (quieto ? 0 : t * 2);
      final o = cabeza + Offset(cos(angulo) * l * .36, sin(angulo) * l * .13);
      final estrella = Path()
        ..addPolygon([
          for (var k = 0; k < 10; k++)
            o +
                Offset.fromDirection(
                  -pi / 2 + pi * k / 5,
                  l * (k.isEven ? .14 : .06),
                ),
        ], true);
      canvas
        ..drawPath(estrella, Paint()..color = const Color(0xFFFFD93B))
        ..drawPath(
          estrella,
          Paint()
            ..color = _tinta
            ..style = PaintingStyle.stroke
            ..strokeWidth = l * .03,
        );
    }
  }

  /// Círculo con signo de pregunta: el animal te perdió de vista.
  void _duda(Canvas canvas, Offset o, double l) {
    final c = o + Offset(0, -l * .08);
    final trazo = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * .055
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(c, l * .21, Paint()..color = const Color(0xFF8DBBFF))
      ..drawCircle(c, l * .21, trazo)
      ..drawPath(
        Path()
          ..moveTo(c.dx - l * .07, c.dy - l * .05)
          ..arcToPoint(
            Offset(c.dx, c.dy + l * .03),
            radius: Radius.circular(l * .075),
            largeArc: true,
          ),
        trazo,
      )
      ..drawLine(c + Offset(0, l * .11), c + Offset(0, l * .11), trazo);
  }

  /// Triángulo con signo de exclamación: el animal te está siguiendo.
  void _alerta(Canvas canvas, Offset o, double l) {
    final marco = Path()
      ..addPolygon([
        o + Offset(0, -l * .3),
        o + Offset(l * .22, l * .08),
        o + Offset(-l * .22, l * .08),
      ], true);
    final trazo = Paint()
      ..color = _tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * .06
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawPath(marco, Paint()..color = const Color(0xFFFF9A1F))
      ..drawPath(marco, trazo)
      ..drawLine(o + Offset(0, -l * .15), o + Offset(0, -l * .05), trazo)
      ..drawLine(o + Offset(0, l * .02), o + Offset(0, l * .02), trazo);
  }

  @override
  bool shouldRepaint(_PintorActores a) =>
      a.escena != escena || a.paleta != paleta || a.quieto != quieto;
}
