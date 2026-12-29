import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/sala.dart';
import 'package:heis_juego/servicios/sala_service.dart';

Jugador _j(String id) => Jugador(id: id, nombre: id, heroe: Heroe.doki);

void main() {
  test('máximo 4 jugadores y código sin distinguir mayúsculas', () async {
    final s = SalaLocalService();
    final sala = await s.crear(_j('1'));
    for (final id in ['2', '3', '4']) {
      await s.unirse(sala.codigo.toLowerCase(), _j(id));
    }
    expect(() => s.unirse(sala.codigo, _j('5')), throwsA(isA<SalaException>()));
    // Quien ya está dentro puede volver a entrar sin duplicarse.
    expect((await s.unirse(sala.codigo, _j('2'))).jugadores, hasLength(4));
  });

  test('un código desconocido falla y la sala vacía se elimina', () async {
    final s = SalaLocalService();
    expect(() => s.unirse('ZZZZ', _j('1')), throwsA(isA<SalaException>()));
    final sala = await s.crear(_j('1'));
    await s.salir(sala.codigo, '1');
    expect(() => s.unirse(sala.codigo, _j('2')), throwsA(isA<SalaException>()));
  });
}
