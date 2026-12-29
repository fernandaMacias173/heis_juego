import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/juego/busqueda.dart';
import 'package:heis_juego/modelos/heroe.dart';

void main() {
  test('todo nivel se puede ganar a pie, sin habilidades', () {
    for (final nivel in nivelesManabi) {
      for (var semilla = 0; semilla < 60; semilla++) {
        final j = Busqueda(
          nivel: nivel,
          heroe: Heroe.gallina,
          azar: Random(semilla),
        );
        expect(j.encontrado, isFalse);
        final minimos = j.pasosRestantes;
        for (var i = 0; i < minimos; i++) {
          final antes = j.pasosRestantes;
          // Busca el movimiento que acerca; si no lo hace, vuelve atrás.
          for (final d in Direccion.values) {
            final origen = j.posicion;
            j.mover(d);
            if (j.pasosRestantes < antes) break;
            j.posicion = origen;
          }
        }
        expect(j.encontrado, isTrue, reason: '${nivel.nombre} $semilla');
      }
    }
  });

  test('los obstáculos bloquean y se anuncian', () {
    final j = Busqueda(nivel: nivelesManabi[0], heroe: Heroe.doki);
    j.posicion = const Casilla(1, 5);
    expect(j.mover(Direccion.derecha), 'Hay agua a la derecha.');
    expect(j.mover(Direccion.arriba), 'Hay una piedra arriba.');
    expect(j.posicion, const Casilla(1, 5));
  });

  test('Violeta cruza el agua y el Gatito rompe piedras', () {
    final v = Busqueda(nivel: nivelesManabi[0], heroe: Heroe.violeta);
    v.posicion = const Casilla(1, 5);
    v.mirando = Direccion.derecha;
    v.usarHabilidad();
    expect(v.posicion, const Casilla(3, 5));
    expect(v.usos, 2);

    final g = Busqueda(nivel: nivelesManabi[0], heroe: Heroe.gatito);
    g.posicion = const Casilla(1, 5);
    g.mirando = Direccion.arriba;
    g.usarHabilidad();
    expect(g.terrenoEn(const Casilla(1, 4)), Terreno.camino);
    expect(g.posicion.y, lessThan(5));
  });

  test('una habilidad sin efecto no gasta usos y hay un máximo de 3', () {
    final v = Busqueda(nivel: nivelesManabi[0], heroe: Heroe.violeta);
    v.mirando = Direccion.abajo;
    v.usarHabilidad();
    expect(v.usos, 3);

    final d = Busqueda(nivel: nivelesManabi[0], heroe: Heroe.doki);
    for (var i = 0; i < 3; i++) {
      d.usarHabilidad();
    }
    expect(d.usarHabilidad(), contains('no quedan usos'));
  });
}
