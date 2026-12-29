import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/juego/catalogo.dart';
import 'package:heis_juego/juego/partida.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/modelos/mundo.dart';

/// Casillas alcanzables desde la puerta usando solo las filas 0..[hasta].
Set<Casilla> _alcanzables(Partida p, int hasta) {
  final vistas = {p.puerta};
  final cola = [p.puerta];
  for (var i = 0; i < cola.length; i++) {
    for (final d in Direccion.values) {
      final c = d.desde(cola[i]);
      if (c.y <= hasta && p.libre(c) && vistas.add(c)) cola.add(c);
    }
  }
  return vistas;
}

void main() {
  test('hay 27 niveles: 3 regiones x 3 zonas x 3 refugios', () {
    expect(totalNiveles, 27);
    for (final r in Region.values) {
      expect(zonas.where((z) => z.region == r), hasLength(3));
    }
    expect(zonas.map((z) => z.animal).toSet(), hasLength(9));
    for (final z in zonas) {
      expect(z.refugios.map((r) => r.tipo), TipoRefugio.values);
    }
  });

  test('todo nivel se puede completar y el peligro nunca encierra', () {
    for (var n = 0; n < totalNiveles; n++) {
      for (var semilla = 0; semilla < 20; semilla++) {
        final p = Partida(
          zona: zonaDe(n),
          refugio: refugioDe(n),
          heroe: Heroe.doki,
          reglas: Reglas.para(ModoAcceso.estandar, pared: true),
          azar: Random(semilla),
        );
        final donde = 'nivel $n, semilla $semilla';
        expect(p.refugio.mapa, hasLength(8), reason: donde);
        expect(p.refugio.mapa.every((f) => f.length == 7), isTrue);
        expect(p.tesoros, hasLength(3), reason: donde);
        expect(p.objetos, hasLength(2), reason: donde);
        expect(p.monedas.length, inInclusiveRange(1, 3), reason: donde);
        expect(p.monedas.any(p.tesoros.contains), isFalse, reason: donde);
        expect(p.monedas.any(p.objetos.containsKey), isFalse, reason: donde);
        expect(p.monedas, isNot(contains(p.dondeEspecial)), reason: donde);
        expect(p.objetos.values, contains(p.zona.animal.debilidad));
        expect(p.animal!.ruta.length, greaterThanOrEqualTo(4));
        final arbustos = [
          for (var y = 0; y < 8; y++)
            for (var x = 0; x < 7; x++)
              if (p.terrenoEn(Casilla(x, y)) == Terreno.arbusto) Casilla(x, y),
        ];
        expect(arbustos.length, greaterThanOrEqualTo(2), reason: donde);
        expect(arbustos.any(p.animal!.ruta.contains), isFalse, reason: donde);

        final todas = _alcanzables(p, 7);
        expect(todas, contains(p.inicio), reason: donde);
        expect(todas, containsAll(p.tesoros), reason: donde);
        // Con cualquier fila cubierta, desde todo lo seco se llega a la puerta.
        for (var f = 0; f < 8; f++) {
          final secas = {
            for (var y = 0; y <= f; y++)
              for (var x = 0; x < 7; x++)
                if (p.libre(Casilla(x, y))) Casilla(x, y),
          };
          expect(_alcanzables(p, f), secas, reason: '$donde, fila $f');
        }
      }
    }
  });
}
