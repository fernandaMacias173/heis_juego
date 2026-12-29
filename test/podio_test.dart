import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/records.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/podio.dart';
import 'package:heis_juego/modelos/sala.dart';

Resultado _r(String nombre, [int? puntos, int tiempo = 60000]) => Resultado(
  jugador: Jugador(id: nombre, nombre: nombre, heroe: Heroe.doki),
  marca: puntos == null ? null : Marca(tiempo: tiempo, puntos: puntos),
);

List<(String, int, int)> _orden(List<Resultado> r) => [
  for (final p in clasificar(r)) (p.resultado.jugador.nombre, p.lugar, p.bono),
];

void main() {
  test('por puntos; solo los dos primeros reciben premio', () {
    expect(
      _orden([_r('a', 1500), _r('b', 3000), _r('c', 900), _r('d', 2000)]),
      [('b', 1, 3), ('d', 2, 2), ('a', 3, 0), ('c', 4, 0)],
    );
  });

  test('a iguales puntos gana quien tardó menos; empate total comparte', () {
    expect(_orden([_r('a', 2000, 50000), _r('b', 2000, 40000)]), [
      ('b', 1, 3),
      ('a', 2, 2),
    ]);
    expect(_orden([_r('a', 2000), _r('b', 2000), _r('c', 1000)]), [
      ('a', 1, 3),
      ('b', 1, 3),
      ('c', 3, 0),
    ]);
  });

  test('quien no termina va al final y no gana premio', () {
    expect(_orden([_r('a'), _r('b', 1000)]), [('b', 1, 3), ('a', 2, 0)]);
    expect(clasificar([_r('a'), _r('b')]).any((p) => p.gano), isFalse);
  });
}
