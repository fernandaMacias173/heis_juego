import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/estado/progreso.dart';
import 'package:heis_juego/estado/records.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/mundo.dart';
import 'package:heis_juego/modelos/tienda.dart';
import 'package:heis_juego/servicios/guia_service.dart';
import 'package:heis_juego/servicios/sala_service.dart';
import 'package:heis_juego/servicios/sonido.dart';
import 'package:shared_preferences/shared_preferences.dart';

var _hoy = DateTime(2026, 1, 1);

/// Simula abrir la app: lee lo que haya guardado en el dispositivo.
Future<AppEstado> _abrir() async {
  final e = AppEstado(
    guia: GuiaService(sonido: SonidoMudo()),
    salas: SalaLocalService(),
    ahora: () => _hoy,
  );
  await e.cargar();
  return e;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('comprar cobra, viste y no deja gastar de más', () async {
    final e = await _abrir();
    expect(e.comprarPrenda(Prenda.lazo), isFalse);
    await e.sumarMonedas(20);
    expect(e.comprarPrenda(Prenda.lazo), isTrue);
    expect(e.comprarPrenda(Prenda.lazo), isFalse, reason: 'ya es suya');
    expect(e.progreso.ropaDe(Heroe.doki), {Prenda.lazo});
    e.vestir(Prenda.lazo);
    expect(e.progreso.ropaDe(Heroe.doki), isEmpty);
    expect(e.comprarEspecial(Especial.pluma), isTrue);
    expect(e.renombrar('Firulais'), isTrue);
    expect(e.progreso.monedas, 20 - 5 - Especial.precio - precioNombre);
  });

  test('todo sigue ahí al cerrar y abrir, jugando solo y en sala', () async {
    var e = await _abrir();
    await e.entrar('Ana', '');
    await e.elegirHeroe(Heroe.violeta);
    await e.sumarMonedas(30);
    e
      ..comprarPrenda(Prenda.corona)
      ..renombrar('Lola');
    await e.guardarResultado(0, 2, {}, {Especial.pluma: 3});

    e = await _abrir();
    expect((e.nombre, e.heroe), ('Ana', Heroe.violeta));
    await e.usarApodo('Anita');
    await e.crearSala();
    expect(e.sala!.jugadores.single.nombre, 'Anita');
    expect(e.progreso.nombreDe(Heroe.violeta), 'Lola');
    await e.sumarMonedas(4);
    await e.guardarResultado(1, 3, {}, {Especial.pluma: 1});
    await e.anotarMarca(1, const Marca(tiempo: 1000, puntos: 50));

    e = await _abrir();
    expect(e.progreso.total, 5);
    // 30 - 15 - 5 + 3 del primer logro + 4.
    expect(e.progreso.monedas, 17);
    expect(e.progreso.ropaDe(Heroe.violeta), {Prenda.corona});
    expect(e.progreso.especiales[Especial.pluma], 1);
    expect(e.apodo, 'Anita');
    expect(e.records.de('Anita', 1)!.puntos, 50);
  });

  test('probar reemplaza solo la prenda del mismo lugar', () async {
    final e = await _abrir();
    await e.sumarMonedas(30);
    e
      ..comprarPrenda(Prenda.lazo)
      ..comprarPrenda(Prenda.bufanda);
    expect(e.progreso.probando(Heroe.doki, Prenda.corona), {
      Prenda.bufanda,
      Prenda.corona,
    });
    expect(e.progreso.ropaDe(Heroe.doki), {Prenda.lazo, Prenda.bufanda});
  });

  test('cada héroe tiene un dibujo en el paquete para cada vista', () async {
    for (final h in Heroe.values) {
      expect({for (final v in Vista.values) h.spriteDe(v)}, hasLength(3));
      for (final v in Vista.values) {
        await rootBundle.load(h.spriteDe(v));
      }
    }
    expect(Vista.frente.girar(-1), Vista.izquierda);
  });

  test('el turno suma lo que sobró y no gasta la ventaja guardada', () async {
    final e = await _abrir();
    await e.guardarResultado(0, 1, {Objeto.aji: 2}, {Especial.pluma: 1});
    await e.elegirVentaja(Ventaja.energia);
    await e.guardarTurno(0, 3, {Objeto.aji: 1}, Especial.pluma, 1);
    expect(e.progreso.inventario[Objeto.aji], 3);
    expect(e.progreso.especiales[Especial.pluma], 2);
    expect(e.progreso.ventaja, Ventaja.energia);
    expect(e.progreso.estrellasDe(0), 3);
  });

  test(
    'amigos en la sala: apodos únicos, máximo 4 y se van con ella',
    () async {
      final e = await _abrir();
      await e.entrar('Ana', '');
      await e.crearSala();
      await e.agregarAmigo(' Luis ', Heroe.violeta);
      for (final malo in ['luis', 'ANA', ' ']) {
        await expectLater(
          e.agregarAmigo(malo, Heroe.doki),
          throwsA(isA<SalaException>()),
        );
      }
      await e.agregarAmigo('Eva', Heroe.gatito);
      await e.agregarAmigo('Leo', Heroe.gallina);
      await expectLater(
        e.agregarAmigo('Sol', Heroe.doki),
        throwsA(isA<SalaException>()),
      );
      await e.quitarAmigo(e.sala!.jugadores.last.id);
      await pumpEventQueue();
      expect(
        [for (final j in e.sala!.jugadores) j.nombre],
        ['Ana', 'Luis', 'Eva'],
      );
      final codigo = e.sala!.codigo;
      await e.salirDeSala();
      await expectLater(e.unirseASala(codigo), throwsA(isA<SalaException>()));
    },
  );

  test('un regalo al día y cada logro se premia una vez', () async {
    final e = await _abrir();
    e
      ..abrirRegalo()
      ..abrirRegalo();
    expect(e.progreso.monedas, monedasRegalo);
    _hoy = DateTime(2026, 1, 2);
    expect(e.regaloListo, isTrue);
    await e.guardarResultado(0, 1, {}, {});
    expect(e.recogerLogros(), [Logro.primero]);
    await e.guardarResultado(0, 1, {}, {});
    expect(e.recogerLogros(), isEmpty);
    expect(e.progreso.monedas, monedasRegalo + Logro.primero.premio);
  });
}
