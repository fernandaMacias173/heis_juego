import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/progreso.dart';
import 'package:heis_juego/estado/records.dart';
import 'package:heis_juego/juego/partida.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/modelos/mundo.dart';

/// Mapa abierto con el animal en la fila 3.
const _abierto = [
  '...P...',
  '.......',
  '.......',
  'a....b.',
  '.......',
  '.......',
  '.#~....',
  '...S...',
];

Partida _partida({
  Heroe heroe = Heroe.doki,
  ModoAcceso modo = ModoAcceso.estandar,
  bool pared = false,
  Ventaja? ventaja,
  Map<Objeto, int> inventario = const {},
  Animal animal = Animal.cangrejo,
  List<String> mapa = _abierto,
}) {
  final p = Partida(
    zona: Zona(
      nombre: 'Prueba',
      provincia: '',
      region: Region.costa,
      animal: animal,
      lon: 0,
      lat: 0,
      historia: '',
      refugios: const [],
    ),
    refugio: Refugio(TipoRefugio.sendero, 'Prueba', '', mapa),
    heroe: heroe,
    reglas: Reglas.para(modo, pared: pared),
    ventaja: ventaja,
    inventario: inventario,
    azar: Random(1),
  );
  p.objetos.clear();
  return p;
}

bool _hubo(List<Suceso> s, Evento e) => s.any((x) => x.evento == e);

void main() {
  test('los tesoros dan estrella y maná, y la puerta pide al menos uno', () {
    final p = _partida();
    p.animal = null;
    p.posicion = const Casilla(3, 1);
    p.tesoros
      ..clear()
      ..addAll({const Casilla(2, 1), const Casilla(6, 1)});
    expect(_hubo(p.mover(Direccion.arriba), Evento.gano), isFalse);
    p.mover(Direccion.abajo);
    expect(_hubo(p.mover(Direccion.izquierda), Evento.tesoro), isTrue);
    expect((p.estrellas, p.mana), (1, 2));
    p.mover(Direccion.derecha);
    expect(_hubo(p.mover(Direccion.arriba), Evento.gano), isTrue);
    expect(p.ganada, isTrue);
  });

  test('el animal avisa antes de perseguir, empuja y quita un corazón', () {
    final p = _partida();
    p.tesoros
      ..clear()
      ..add(const Casilla(6, 7));
    p.posicion = const Casilla(3, 3);
    final primero = p.avanzar(900);
    expect(_hubo(primero, Evento.alerta), isTrue);
    expect(p.animal!.posicion, const Casilla(0, 3));
    final todos = [for (var i = 0; i < 4; i++) ...p.avanzar(900)];
    expect(_hubo(todos, Evento.golpe), isTrue);
    expect(p.energia, 2);
    expect(p.posicion, isNot(const Casilla(3, 3)));
  });

  test('sin energía se pierde', () {
    final p = _partida()..energia = 1;
    p.posicion = const Casilla(0, 4);
    p.animal!.posicion = const Casilla(0, 3);
    expect(_hubo(p.mover(Direccion.arriba), Evento.perdio), isTrue);
    expect(p.perdida, isTrue);
  });

  test('atacar exige maná y cercanía; el mareo es temporal', () {
    final p = _partida();
    p.posicion = const Casilla(0, 5);
    p.atacar();
    expect(p.animal!.mareado, isFalse);
    p.mana = 2;
    expect(_hubo(p.atacar(), Evento.mareo), isTrue);
    expect(p.mana, 0);
    p.avanzar(5900);
    expect(p.animal!.mareado, isTrue);
    p.avanzar(200);
    expect(p.animal!.mareado, isFalse);

    p
      ..mana = 2
      ..posicion = const Casilla(6, 7)
      ..atacar();
    expect(p.mana, 2, reason: 'lejos no gasta');
  });

  test('los objetos se recogen, se guardan y lejos no se gastan', () {
    final p = _partida(inventario: {Objeto.aji: 1, Objeto.pescado: 1});
    p.tesoros
      ..clear()
      ..add(const Casilla(6, 7));
    p.objetos[const Casilla(3, 6)] = Objeto.aji;
    p.mover(Direccion.arriba);
    expect(p.inventario[Objeto.aji], 2);
    expect(p.objetosRecogidos, 1);
    p.usarObjeto(Objeto.pescado);
    expect(p.inventario[Objeto.pescado], 1);
  });

  test('cada animal: una debilidad, una inmunidad y lo demás normal', () {
    /// Prueba [o] contra [a] con el animal justo encima del héroe.
    (List<Suceso>, Partida) usar(Animal a, Objeto o) {
      final p = _partida(animal: a, inventario: {o: 1});
      p.tesoros
        ..clear()
        ..add(const Casilla(6, 7));
      p.posicion = const Casilla(0, 4);
      p.animal!.posicion = const Casilla(0, 3);
      final s = p.usarObjeto(o);
      if (o == Objeto.mora) s.addAll(p.mover(Direccion.arriba));
      return (s, p);
    }

    for (final a in Animal.values) {
      expect(a.debilidad, isNot(a.inmune));
      for (final o in Objeto.values) {
        final (s, p) = usar(a, o);
        final donde = '${a.name} con ${o.name}';
        expect(_hubo(s, Evento.superEfectivo), o == a.debilidad, reason: donde);
        expect(_hubo(s, Evento.inmune), o == a.inmune, reason: donde);
        expect(p.animal!.mareado, o != a.inmune, reason: donde);
        expect(p.energia, 3, reason: donde);
        // Lo que no le afecta no se gasta; el escudo sí, porque protegió.
        final gastado = o != a.inmune || o == Objeto.mora;
        expect(p.inventario[o], gastado ? 0 : 1, reason: donde);
        // El mareo normal dura 6 s; el súper efectivo, 12 s.
        p.avanzar(6500);
        expect(p.animal!.mareado, o == a.debilidad, reason: donde);
      }
    }
  });

  group('sigilo', () {
    const mapa = [
      '...P...',
      '.......',
      '.......',
      'a....b.',
      '.#.....',
      '..*....',
      '.......',
      '...S...',
    ];

    test('un arbusto esconde del animal que patrulla', () {
      final p = _partida(mapa: mapa)..posicion = const Casilla(2, 5);
      p.animal!.posicion = const Casilla(2, 3);
      expect(p.escondido, isTrue);
      expect(_hubo(p.avanzar(900), Evento.alerta), isFalse);
      p.posicion = const Casilla(3, 6);
      p.animal!.posicion = const Casilla(3, 3);
      expect(_hubo(p.avanzar(900), Evento.alerta), isTrue);
    });

    test('una roca o un arbusto en medio tapan la vista', () {
      final p = _partida(mapa: mapa)..posicion = const Casilla(1, 5);
      p.animal!.posicion = const Casilla(1, 3);
      expect(_hubo(p.avanzar(900), Evento.alerta), isFalse);
      p.posicion = const Casilla(2, 6);
      p.animal!.posicion = const Casilla(2, 3);
      expect(_hubo(p.avanzar(900), Evento.alerta), isFalse);
    });

    test('al esconderse a tiempo pierde el rastro, busca y vuelve', () {
      final p = _partida(mapa: mapa)..posicion = const Casilla(2, 6);
      p.animal!.posicion = const Casilla(5, 6);
      expect(_hubo(p.avanzar(900), Evento.alerta), isTrue);
      expect(p.animal!.persiguiendo, isTrue);
      p.mover(Direccion.arriba);
      expect(_hubo(p.avanzar(900), Evento.rastroPerdido), isTrue);
      expect(p.animal!.buscando, isTrue);
      final despues = [for (var i = 0; i < 20; i++) ...p.avanzar(900)];
      expect(_hubo(despues, Evento.golpe), isFalse);
      expect(p.animal!.buscando, isFalse);
      expect(p.animal!.posicion.y, 3, reason: 'volvió a su ronda');
    });

    test('con el animal al lado, el arbusto no sirve', () {
      final p = _partida(mapa: mapa)..posicion = const Casilla(2, 6);
      p.animal!.posicion = const Casilla(3, 6);
      p.avanzar(900);
      p.mover(Direccion.arriba);
      p.animal!.posicion = const Casilla(3, 5);
      expect(_hubo(p.avanzar(900), Evento.golpe), isTrue);
    });
  });

  test('la puntuación premia huevos, objetos y rapidez', () {
    final p = _partida()..animal = null;
    p.estrellas = 2;
    p.objetosRecogidos = 1;
    p.avanzar(30000);
    expect((p.tiempo, p.puntos), (30000, 2000 + 200 + 900));
    p.avanzar(600000);
    expect(p.puntos, 2200);
  });

  test('los récords guardan lo mejor de cada perfil', () {
    var r = const Records();
    const primera = Marca(tiempo: 65000, puntos: 2000);
    expect(r.comparar('Ana', 0, primera).hay, isFalse);
    r = r.con('Ana', 0, primera);
    const rapida = Marca(tiempo: 40000, puntos: 1500);
    final m = r.comparar('Ana', 0, rapida);
    expect((m.tiempo, m.puntos), (true, false));
    r = r
        .con('Ana', 0, rapida)
        .con('Luis', 0, const Marca(tiempo: 50000, puntos: 3000));
    r = Records.deTexto(r.aTexto());
    expect((r.de('Ana', 0)!.reloj, r.de('Ana', 0)!.puntos), ('0:40', 2000));
    expect(r.perfiles, ['Luis', 'Ana']);
    expect(r.lider(0), 'Luis');
    expect(r.lider(1), isNull);
    expect(primera.reloj, '1:05');
    expect(Records.deTexto('roto').perfiles, isEmpty);
  });

  test('la pared avisa, avanza, empuja y al final obliga a reintentar', () {
    final p = _partida(pared: true);
    p.animal = null;
    p.tesoros
      ..clear()
      ..addAll({const Casilla(0, 0), const Casilla(6, 0)});
    expect(_hubo(p.avanzar(12100), Evento.avisoPared), isTrue);
    final s = p.avanzar(3000);
    expect(_hubo(s, Evento.golpe), isTrue);
    expect(p.filaPared, 7);
    expect(p.posicion.y, lessThan(7));
    for (var i = 0; i < 1000 && !p.terminada; i++) {
      p.avanzar(100);
    }
    expect(p.perdida, isTrue);
  });

  test('si el peligro cubre todos los huevos sin estrellas, se reintenta', () {
    final p = _partida(pared: true);
    p.tesoros
      ..clear()
      ..add(const Casilla(0, 7));
    expect(_hubo(p.avanzar(15000), Evento.perdio), isTrue);
  });

  test('las ventajas y el ritmo por modo se aplican', () {
    expect(_partida(ventaja: Ventaja.habilidad).usos, 5);
    expect(_partida(ventaja: Ventaja.energia).energia, 4);
    final p = _partida(ventaja: Ventaja.tiempo, pared: true)..animal = null;
    p.avanzar(24900);
    expect(p.filaPared, 8);
    final normal = Reglas.para(ModoAcceso.estandar, pared: true);
    for (final m in [ModoAcceso.visual, ModoAcceso.suave]) {
      final lento = Reglas.para(m, pared: true);
      expect(lento.pasoAnimal, greaterThan(normal.pasoAnimal));
      expect(lento.pasoPared, greaterThan(normal.pasoPared));
    }
  });

  test('habilidades: Violeta cruza agua y el Gatito rompe obstáculos', () {
    final v = _partida(heroe: Heroe.violeta)..animal = null;
    v
      ..posicion = const Casilla(2, 5)
      ..mirando = Direccion.abajo
      ..usarHabilidad();
    expect(v.posicion, const Casilla(2, 7));
    final g = _partida(heroe: Heroe.gatito)..animal = null;
    g
      ..posicion = const Casilla(1, 7)
      ..mirando = Direccion.arriba
      ..usarHabilidad();
    expect(g.terrenoEn(const Casilla(1, 6)), Terreno.camino);
    expect(g.posicion, const Casilla(1, 4));
  });

  test('partidas al azar nunca fallan ni dejan al héroe en mal sitio', () {
    final azar = Random(7);
    for (var i = 0; i < 300; i++) {
      final p = _partida(
        heroe: Heroe.values[i % 4],
        pared: true,
        inventario: {for (final o in Objeto.values) o: 2},
      );
      for (var t = 0; t < 1200 && !p.terminada; t++) {
        p.avanzar(100);
        switch (azar.nextInt(12)) {
          case < 4:
            p.mover(Direccion.values[azar.nextInt(4)]);
          case 4:
            p.usarHabilidad();
          case 5:
            p.atacar();
          case 6:
            p.usarObjeto(Objeto.values[azar.nextInt(3)]);
        }
        if (!p.terminada) expect(p.libre(p.posicion), isTrue);
      }
      expect(p.terminada, isTrue);
    }
  });

  test('el progreso guarda lo mejor, desbloquea y sobrevive al texto', () {
    var g = const Progreso();
    expect((g.abierto(0), g.abierto(1)), (true, false));
    g = g.conResultado(0, 3, {Objeto.mora: 2}).conVentaja(Ventaja.energia);
    g = Progreso.deTexto(g.aTexto());
    expect((g.estrellasDe(0), g.abierto(1)), (3, true));
    expect(g.inventario, {Objeto.mora: 2});
    expect(g.ventaja, Ventaja.energia);
    g = g.conResultado(0, 1, {});
    expect((g.estrellasDe(0), g.ventaja), (3, null));
    expect(Progreso.deTexto('roto').total, 0);
  });
}
