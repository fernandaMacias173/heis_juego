import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/estado/records.dart';
import 'package:heis_juego/main.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/modelos/podio.dart';
import 'package:heis_juego/modelos/sala.dart';
import 'package:heis_juego/modelos/tienda.dart';
import 'package:heis_juego/pantallas/escucha_sala.dart';
import 'package:heis_juego/pantallas/pantalla_juego.dart';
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

/// Cuenta lo que en Firestore serían escrituras.
class _Contador extends SalaLocalService {
  _Contador() : super(enLinea: true);

  int escrituras = 0;

  @override
  Future<void> iniciar(String codigo, int nivel) {
    escrituras++;
    return super.iniciar(codigo, nivel);
  }

  @override
  Future<void> publicar(String codigo, String id, String clave, Resultado r) {
    escrituras++;
    return super.publicar(codigo, id, clave, r);
  }

  @override
  Future<void> actualizar(String codigo, Jugador jugador) {
    escrituras++;
    return super.actualizar(codigo, jugador);
  }
}

/// Ana crea la sala y Luis entra; se dibuja el teléfono de uno de los dos.
Future<(AppEstado, AppEstado, NavigatorState)> _sala(
  WidgetTester t,
  Size tamano,
  double letra, {
  bool verAna = false,
}) async {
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
  await ana.crearSala(enLinea: true);
  await luis.unirseASala(ana.sala!.codigo);
  await t.pumpWidget(HeisApp(estado: verAna ? ana : luis));
  await t.pumpAndSettle();
  return (ana, luis, t.state<NavigatorState>(find.byType(Navigator).first));
}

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

  test('la salida llega a todos una vez y con la misma carrera', () async {
    final servidor = _Contador();
    final ana = await _telefono(servidor, 'Ana');
    final luis = await _telefono(servidor, 'Luis');
    await ana.crearSala(enLinea: true);
    await ana.iniciarCarrera(0); // Antes de que entre Luis.
    await luis.unirseASala(ana.sala!.codigo);
    await pumpEventQueue();
    expect(luis.salida.value, isNull, reason: 'no arranca lo ya empezado');
    expect((ana.soyAnfitrion, luis.soyAnfitrion), (true, false));

    // Luis ya había jugado ese refugio: aun así comparten carrera.
    luis.publicarResultado(0, _r(luis, 500));
    await pumpEventQueue();
    servidor.escrituras = 0;
    await ana.iniciarCarrera(0);
    await pumpEventQueue();
    final clave = ana.salida.value!.clave;
    expect(luis.salida.value!.clave, clave);
    expect(ana.sala!.resultados[clave], isNull);
    var salidas = 0;
    luis.salida.addListener(() => salidas++);
    ana.publicarResultado(0, _r(ana, 1000), carrera: clave);
    luis.publicarResultado(0, _r(luis, 2000), carrera: clave);
    await pumpEventQueue();
    expect(salidas, 0);
    expect(luis.sala!.completa(clave), isTrue);
    expect(servidor.escrituras, 3, reason: '1 al iniciar y 1 cada quien');

    // Si el creador se va, manda el siguiente.
    await ana.salirDeSala();
    await pumpEventQueue();
    expect(luis.soyAnfitrion, isTrue);
  });

  test('lee la salida y descarta las dañadas', () {
    Sala con(Object? inicio) => leerSala('ABCD', {'inicio': inicio});
    final en = Timestamp.fromMillisecondsSinceEpoch(5000);
    final s = con({'nivel': 3, 'vuelta': 1, 'en': en});
    expect((s.inicio!.clave, s.inicio!.en), ('n3v1', 5000));
    expect(s.vueltaNueva(3), 2);
    expect(s.vueltaNueva(4), 0);
    for (final malo in [
      null,
      7,
      {'nivel': 3, 'vuelta': 0},
      {'nivel': 27, 'vuelta': 0, 'en': en},
      {'nivel': -1, 'vuelta': 0, 'en': en},
    ]) {
      expect(con(malo).inicio, isNull);
    }
  });

  for (final (nombre, letra, tamano) in [
    ('vertical', 1.0, const Size(384, 784)),
    ('letra doble', 2.0, const Size(384, 784)),
    ('acostado', 1.0, const Size(667, 375)),
    ('ancho', 1.0, const Size(1280, 600)),
  ]) {
    testWidgets('invitado: cuenta atrás, aviso y podio ($nombre)', (t) async {
      final (ana, luis, nav) = await _sala(t, tamano, letra);
      // Está en otra pantalla, con un diálogo abierto encima.
      nav.push(
        MaterialPageRoute<void>(
          settings: rutaMapa,
          builder: (_) => const PantallaMapa(),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Espera a Ana'), findsOneWidget);
      showDialog<void>(
        context: nav.context,
        builder: (_) => const AlertDialog(title: Text('Otro')),
      );
      await t.pumpAndSettle();

      await ana.iniciarCarrera(4);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Otro'), findsNothing);
      expect(find.text('¡Prepárate!'), findsOneWidget);
      for (final n in ['3', '2', '1']) {
        await t.pump(const Duration(seconds: 1));
        expect(find.text(n), findsWidgets);
        expect(find.byType(PantallaJuego), findsOneWidget);
      }
      await t.pump(const Duration(seconds: 1));
      expect(luis.guia.subtitulo.value, '¡A buscar!');
      expect(find.text('¡Empezar!'), findsNothing);

      // Ana cruza: el mensaje sale arriba y se va solo.
      final clave = luis.salida.value!.clave;
      ana.publicarResultado(4, _r(ana, 3000), carrera: clave);
      await t.pump();
      await t.pump();
      final aviso = find.text('¡Ana ya cruzó, te está esperando!');
      expect(aviso, findsOneWidget);
      expect(t.getRect(aviso).bottom, lessThan(90));
      await t.pump(const Duration(seconds: 5));
      expect(aviso, findsNothing);

      // Ana ya quiere otra: a Luis no se le corta la suya.
      await ana.iniciarCarrera(0);
      await t.pump();
      await t.pump();
      expect(find.textContaining('Ana empezó'), findsWidgets);
      expect(find.text('¡Prepárate!'), findsNothing);
      await t.pump(const Duration(seconds: 5));

      // Se rinde, ve el podio y ahí le llega la siguiente.
      await t.tap(find.byTooltip('Pausa'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Terminar mi turno'));
      await t.tap(find.text('Terminar mi turno'));
      await t.pumpAndSettle();
      expect(find.byType(PantallaPodio), findsOneWidget);
      expect(find.text('Siguiente refugio'), findsNothing);
      expect(find.text('Volver al mapa'), findsOneWidget);
      await ana.iniciarCarrera(1);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('¡Prepárate!'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      expect(find.byType(PantallaPodio), findsNothing);
      expect(find.byType(PantallaJuego), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('el creador da la salida y también cuenta', (t) async {
    final (ana, luis, nav) = await _sala(
      t,
      const Size(384, 784),
      1,
      verAna: true,
    );
    nav.push(
      MaterialPageRoute<void>(
        settings: rutaMapa,
        builder: (_) => const PantallaMapa(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Jugar partida: '));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(luis.salida.value!.nivel, 0);
    expect(find.text('¡Prepárate!'), findsOneWidget);
    expect(find.text('Ana · Luis'), findsOneWidget);
    // Salir a media cuenta no deja nada corriendo.
    nav.pop();
    await t.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(PantallaMapa), findsOneWidget);
    expect(ana.avisoEnPartida, isNull);
    // Luis sigue jugando: pregunta antes de empezar otra.
    await t.tap(find.textContaining('Jugar partida: '));
    await t.pumpAndSettle();
    expect(find.text('¿Empezar otra partida?'), findsOneWidget);
    await t.tap(find.text('Esperar'));
    await t.pumpAndSettle();
    expect(ana.salida.value!.vuelta, 0);
    await t.pump(const Duration(seconds: 5));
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
