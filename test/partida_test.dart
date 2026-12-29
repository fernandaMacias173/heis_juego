import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/progreso.dart';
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
}) {
  final p = Partida(
    zona: const Zona(
      nombre: 'Prueba',
      provincia: '',
      region: Region.costa,
      animal: Animal.cangrejo,
      lon: 0,
      lat: 0,
      historia: '',
      refugios: [],
    ),
    refugio: const Refugio(TipoRefugio.sendero, 'Prueba', '', _abierto),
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

  test('los objetos se guardan y los tres marean al animal', () {
    final p = _partida(inventario: {for (final o in Objeto.values) o: 1});
    p.tesoros
      ..clear()
      ..add(const Casilla(6, 7));
    p.objetos[const Casilla(3, 6)] = Objeto.aji;
    p.mover(Direccion.arriba);
    expect(p.inventario[Objeto.aji], 2);

    p.usarObjeto(Objeto.pescado);
    expect(p.inventario[Objeto.pescado], 1, reason: 'lejos no se gasta');

    p.posicion = const Casilla(0, 5);
    p.usarObjeto(Objeto.pescado);
    expect(p.animal!.mareado, isTrue);
    expect(p.inventario[Objeto.pescado], 0);

    p.avanzar(6100);
    p.posicion = const Casilla(0, 4);
    p.animal!.posicion = const Casilla(0, 3);
    p.mirando = Direccion.arriba;
    p.usarObjeto(Objeto.aji);
    expect(p.animal!.mareado, isTrue);
    expect(p.posicion, const Casilla(0, 1));

    p.avanzar(6100);
    p.usarObjeto(Objeto.mora);
    p.animal!.posicion = const Casilla(0, 2);
    final s = p.mover(Direccion.abajo);
    expect(_hubo(s, Evento.mareo), isTrue);
    expect((p.energia, p.escudo), (3, false));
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
