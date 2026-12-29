import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/estado/records.dart';
import 'package:heis_juego/main.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/modelos/podio.dart';
import 'package:heis_juego/modelos/sala.dart';
import 'package:heis_juego/modelos/tienda.dart';
import 'package:heis_juego/pantallas/pantalla_mapa.dart';
import 'package:heis_juego/pantallas/pantalla_podio.dart';
import 'package:heis_juego/pantallas/pantalla_seleccion.dart';
import 'package:heis_juego/servicios/guia_service.dart';
import 'package:heis_juego/servicios/sala_firestore_service.dart';
import 'package:heis_juego/servicios/sala_service.dart';
import 'package:heis_juego/servicios/sonido.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Un teléfono conectado al [servidor] de mentira.
Future<AppEstado> _telefono(SalaService servidor, String nombre) async {
  final e = AppEstado(
    guia: GuiaService(sonido: SonidoMudo()),
    salas: SalaLocalService(),
    salasEnLinea: servidor,
  );
  await e.cargar();
  await e.entrar(nombre, '');
  return e;
}

Resultado _r(AppEstado e, [int? puntos]) => Resultado(
  jugador: e.yo,
  marca: puntos == null ? null : Marca(tiempo: 60000, puntos: puntos),
);

class _SinRed extends SalaLocalService {
  @override
  Future<String> identificarse() async => throw const SalaException('Sin red.');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('dos teléfonos: se ven, compiten y cada uno cobra lo suyo', () async {
    final servidor = SalaLocalService(enLinea: true);
    final ana = await _telefono(servidor, 'Ana');
    final luis = await _telefono(servidor, 'Luis');
    await ana.crearSala(enLinea: true);
    await luis.unirseASala(ana.sala!.codigo.toLowerCase());
    await pumpEventQueue();
    expect([for (final j in ana.sala!.jugadores) j.nombre], ['Ana', 'Luis']);

    final clave = ana.publicarResultado(0, _r(ana, 1000));
    await pumpEventQueue();
    expect(luis.sala!.faltan(clave).single.nombre, 'Luis');
    expect(ana.progreso.monedas, 0, reason: 'falta Luis');
    expect(luis.publicarResultado(0, _r(luis, 2000)), clave);
    await pumpEventQueue();
    for (final e in [ana, luis]) {
      expect(
        [for (final p in e.sala!.puestos(clave)) p.resultado.jugador.nombre],
        ['Luis', 'Ana'],
      );
    }
    expect((ana.progreso.monedas, luis.progreso.monedas), (2, 3));

    // La revancha es otra carrera, y nada se cobra dos veces.
    final revancha = ana.publicarResultado(0, _r(ana, 3000));
    expect(revancha, isNot(clave));
    await luis.salirDeSala();
    await luis.unirseASala(ana.sala!.codigo);
    await pumpEventQueue();
    expect((ana.progreso.monedas, luis.progreso.monedas), (2, 3));
  });

  test('si alguien se va sin jugar, no deja a los demás esperando', () async {
    final servidor = SalaLocalService(enLinea: true);
    final [ana, luis, eva] = [
      for (final n in ['Ana', 'Luis', 'Eva']) await _telefono(servidor, n),
    ];
    await ana.crearSala(enLinea: true);
    await luis.unirseASala(ana.sala!.codigo);
    await eva.unirseASala(ana.sala!.codigo);
    ana.publicarResultado(0, _r(ana, 1000));
    luis.publicarResultado(0, _r(luis));
    await pumpEventQueue();
    expect(ana.progreso.monedas, 0);
    await eva.salirDeSala();
    await pumpEventQueue();
    expect((ana.progreso.monedas, luis.progreso.monedas), (3, 0));
  });

  test('jugar un refugio cerrado en la sala no lo desbloquea', () async {
    final e = await _telefono(SalaLocalService(enLinea: true), 'Ana');
    await e.guardarTurno(5, 3, {}, Especial.pluma, 0);
    expect(e.progreso.estrellasDe(5), 0);
    expect(e.progreso.abierto(6), isFalse);
  });

  test('sin red, la sala por turnos sigue funcionando', () async {
    final e = await _telefono(_SinRed(), 'Ana');
    await expectLater(
      e.crearSala(enLinea: true),
      throwsA(isA<SalaException>()),
    );
    expect(e.sala, isNull);
    await e.crearSala();
    await e.agregarAmigo('Luis', Heroe.violeta);
    expect(e.sala!.jugadores, hasLength(2));
  });

  test('lee documentos incompletos o dañados sin fallar', () {
    final s = leerSala('ABCD', {
      'jugadores': {
        'b': {'nombre': 'Luis', 'heroe': 'dragon', 'entro': 2},
        'a': {
          'nombre': 'Ana',
          'heroe': 'gatito',
          'ropa': ['lazo', 7],
          'entro': 1,
        },
        'c': 'basura',
      },
      'resultados': {
        'a': {
          'n0v0': {'nombre': 'Ana', 'puntos': 1500, 'tiempo': 40000},
          'n99v0': {'puntos': 1},
          'x': 3,
        },
        'b': {'n0v0': null},
      },
    });
    expect([for (final j in s.jugadores) j.id], ['c', 'a', 'b']);
    expect(s.jugadores[1].ropa, {Prenda.lazo});
    expect(s.resultados.keys, ['n0v0']);
    expect(s.resultados['n0v0']!['a']!.marca!.puntos, 1500);
    expect(s.resultados['n0v0']!['b']!.marca, isNull);
    expect(leerSala('ABCD', {}).jugadores, isEmpty);
    expect(Sala.leerClave('n26v3'), (26, 3));
  });

  for (final (letra, tamano) in [
    (1.0, const Size(384, 800)),
    (2.0, const Size(384, 800)),
    (1.0, const Size(1280, 600)),
  ]) {
    testWidgets('pantallas de la sala en línea (x$letra, $tamano)', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = tamano;
      t.platformDispatcher.textScaleFactorTestValue = letra;
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final servidor = SalaLocalService(enLinea: true);
      final ana = await _telefono(servidor, 'Ana');
      final luis = await _telefono(servidor, 'Luis');
      await ana.elegirModo(ModoAcceso.suave);
      await t.pumpWidget(HeisApp(estado: ana));
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute<void>(builder: (_) => const PantallaSeleccion()),
      );
      await t.pumpAndSettle();
      Future<void> tocar(Finder f) async {
        if (f.evaluate().isEmpty) {
          await t.scrollUntilVisible(
            f,
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tocar(find.text('Sala con amigos'));
      await tocar(find.text('Crear sala en línea'));
      expect(ana.sala!.enLinea, isTrue);
      expect(find.text('Agregar amigo'), findsNothing);
      await luis.unirseASala(ana.sala!.codigo);
      await t.pumpAndSettle();
      expect(ana.guia.subtitulo.value, 'Luis entró a la sala.');

      nav.push(MaterialPageRoute<void>(builder: (_) => const PantallaMapa()));
      await t.pumpAndSettle();
      luis.publicarResultado(3, _r(luis, 2000));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.textContaining('Te toca: '),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      final clave = ana.publicarResultado(3, _r(ana, 1000));
      await luis.usarApodo('Lucho');
      await t.pumpAndSettle();
      await tocar(find.textContaining('Podio: '));
      expect(find.byType(PantallaPodio), findsOneWidget);
      expect(ana.guia.subtitulo.value, contains('¡Ganador! Lugar 1: Luis'));
      nav.pop();
      await t.pumpAndSettle();

      // Un podio abierto a medias se completa solo.
      final otra = ana.publicarResultado(3, _r(ana, 1000));
      expect(otra, isNot(clave));
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => PantallaPodio(
            refugio: 'X',
            puestos: const [],
            clave: otra,
            soloVer: true,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('¡Ganador!'), findsNothing);
      expect(ana.guia.subtitulo.value, contains('falta Luis'));
      luis.publicarResultado(3, _r(luis, 500));
      await t.pumpAndSettle();
      expect(find.text('¡Ganador!'), findsOneWidget);
      expect(find.text('Volver al mapa'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 1));
    });
  }
}
