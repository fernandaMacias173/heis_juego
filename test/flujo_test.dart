import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/estado/records.dart';
import 'package:heis_juego/juego/partida.dart';
import 'package:heis_juego/main.dart';
import 'package:heis_juego/juego/catalogo.dart';
import 'package:heis_juego/modelos/heroe.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/modelos/tienda.dart';
import 'package:heis_juego/pantallas/pantalla_juego.dart';
import 'package:heis_juego/pantallas/pantalla_podio.dart';
import 'package:heis_juego/servicios/guia_service.dart';
import 'package:heis_juego/servicios/sala_service.dart';
import 'package:heis_juego/servicios/sonido.dart';
import 'package:heis_juego/widgets/escena.dart';
import 'package:heis_juego/widgets/heroe_vestido.dart';
import 'package:heis_juego/widgets/tarjeta_opcion.dart';
import 'package:heis_juego/widgets/tocable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abre la app. Con [quieto] se reducen las animaciones para poder esperar a
/// que la pantalla se estabilice.
Future<AppEstado> _abrir(
  WidgetTester tester, {
  Size tamano = const Size(384, 800),
  double letra = 1,
  bool quieto = true,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = tamano;
  tester.platformDispatcher.textScaleFactorTestValue = letra;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: quieto);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final estado = AppEstado(
    guia: GuiaService(sonido: SonidoMudo()),
    salas: SalaLocalService(),
  );
  await estado.cargar();
  await tester.pumpWidget(HeisApp(estado: estado));
  await tester.pump(const Duration(milliseconds: 500));
  return estado;
}

/// Recorre las pantallas; cualquier desborde o excepción hace fallar.
Future<void> _recorrer(
  WidgetTester tester,
  ModoAcceso modo, {
  Size tamano = const Size(384, 800),
  double letra = 1,
}) async {
  final estado = await _abrir(tester, tamano: tamano, letra: letra);

  Future<void> tocar(Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  await tocar(find.text(modo.titulo));
  if (modo.dobleToque) {
    expect(find.text('Toca otra vez para entrar'), findsOneWidget);
    await tocar(find.text(modo.titulo));
  }
  expect(estado.modo, modo);

  await tocar(find.text('Jugar como invitado'));
  await tocar(find.text('Sala con amigos'));
  await tocar(find.text('Crear sala'));
  expect(find.text(estado.sala!.codigo), findsOneWidget);
  await tocar(find.text('Gatito Negro'));
  expect(estado.sala!.jugadores.single.heroe.name, 'gatito');

  await tocar(find.text('Jugar con Gatito Negro'));
  await tocar(find.text('Jugar: Sendero del río'));
  await tocar(find.text('¡Empezar!'));
  await tocar(find.byTooltip('Izquierda'));
  await tocar(find.text('Atacar'));
  expect(estado.guia.subtitulo.value, contains('maná'));
  await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
  await tester.pump();
  expect(estado.guia.subtitulo.value, contains('La puerta está'));
  await tocar(find.byTooltip('Pausa'));
  await tocar(find.text('Ir al mapa'));
  expect(find.text('Mapa de Ecuador'), findsOneWidget);
  expect(tester.takeException(), isNull);
}

void main() {
  for (final modo in ModoAcceso.values) {
    testWidgets('flujo completo en modo ${modo.name} (Galaxy A13)', (t) async {
      await _recorrer(t, modo);
    });
  }

  testWidgets('no se desborda con letra al doble', (t) async {
    await _recorrer(t, ModoAcceso.auditivo, letra: 2);
  });

  testWidgets('flujo en ventana de Chrome', (t) async {
    await _recorrer(t, ModoAcceso.estandar, tamano: const Size(1280, 600));
  });

  testWidgets('los 4 botones caben sin desplazar en Chrome', (t) async {
    await _abrir(t, tamano: const Size(1366, 600));
    final lista = t.state<ScrollableState>(find.byType(Scrollable).first);
    expect(find.byType(TarjetaOpcion), findsNWidgets(4));
    expect(lista.position.maxScrollExtent, 0);
  });

  testWidgets('Estándar: voz apagada y sin subtítulos; Visual: con ambos', (
    t,
  ) async {
    final estado = await _abrir(t);
    expect(estado.guia.vozActiva.value, isTrue, reason: 'primera apertura');
    await t.tap(find.text('Estándar'));
    await t.pumpAndSettle();
    expect(estado.guia.vozActiva.value, isFalse);
    expect(find.byIcon(Icons.closed_caption), findsNothing);
    await t.tap(find.byTooltip('Activar voz'));
    expect(estado.guia.vozActiva.value, isTrue);
    await estado.elegirModo(ModoAcceso.visual);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.closed_caption), findsOneWidget);
  });

  testWidgets('con animaciones: el tiempo corre, se pausa y no hay errores', (
    t,
  ) async {
    await _abrir(t, quieto: false);
    Future<void> tocar(Finder f) async {
      await t.tap(f);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 120));
      }
    }

    await tocar(find.text('Estándar'));
    await tocar(find.text('Jugar como invitado'));
    await tocar(find.text('Jugar con Doki'));
    await t.ensureVisible(find.text('Jugar: Sendero del río'));
    await t.pump();
    await tocar(find.text('Jugar: Sendero del río'));
    await tocar(find.text('¡Empezar!'));
    // La primera fila se cubre a los 15 s y empuja al héroe, que no se mueve.
    for (var i = 0; i < 160; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byIcon(Icons.favorite_border), findsWidgets);
    await tocar(find.byTooltip('Pausa'));
    expect(find.text('Continuar'), findsOneWidget);
    await t.pump(const Duration(minutes: 3));
    expect(find.text('Intentar otra vez'), findsNothing);
    expect(t.takeException(), isNull);
  });

  for (final letra in [1.0, 2.0]) {
    testWidgets('guía, récord y tabla de récords (letra x$letra)', (t) async {
      final estado = await _abrir(t, letra: letra);
      Future<void> tocar(Finder f) async {
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tocar(find.text('Estándar'));
      await tocar(find.text('Jugar como invitado'));
      await tocar(find.text('Jugar con Doki'));
      // Marca previa fácil de superar.
      await estado.anotarMarca(0, const Marca(tiempo: 900000, puntos: 10));
      await tocar(find.text('Guía'));
      for (final (pestana, texto) in [
        ('Héroes', 'Mamá Valiente'),
        ('Fauna', 'Cómo pasar sin que te vean'),
        ('Frutas y objetos', 'Pescado: onda de choque'),
        ('El Gavilán Gris', 'Es daltónico'),
      ]) {
        await tocar(find.widgetWithText(Tab, pestana));
        await t.scrollUntilVisible(
          find.text(texto),
          150,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
      }
      await t.tap(find.byTooltip('Atrás'));
      await t.pumpAndSettle();

      await tocar(find.text('Jugar: Sendero del río'));
      await tocar(find.text('¡Empezar!'));
      // Deja al héroe junto a la puerta con dos estrellas.
      final partida = t.widget<Escena>(find.byType(Escena)).partida;
      partida
        ..animal = null
        ..estrellas = 2
        ..posicion = Direccion.abajo.desde(partida.puerta);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await t.pumpAndSettle();
      expect(find.text('¡Refugio completado!'), findsOneWidget);
      expect(find.text('¡Nuevo récord!'), findsOneWidget);
      expect(find.text('${partida.puntos} pts'), findsOneWidget);
      await tocar(find.text('Ir al mapa'));

      await tocar(find.text('Récords'));
      expect(find.text('Invitado (tú)'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  for (final (letra, tamano) in [
    (1.0, const Size(384, 800)),
    (2.0, const Size(384, 800)),
    (1.0, const Size(1280, 600)),
  ]) {
    testWidgets('tienda, regalo y cómic final (x$letra, $tamano)', (t) async {
      final estado = await _abrir(t, letra: letra, tamano: tamano);
      Future<void> tocar(Finder f) async {
        // Lo que ya se puede tocar no se desplaza: movería las pestañas.
        if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
        await t.pump(const Duration(seconds: 3)); // Se va el aviso.
        await t.pumpAndSettle();
      }

      // Todo listo menos el último refugio.
      for (var n = 0; n < totalNiveles - 1; n++) {
        await estado.guardarResultado(n, 1, {}, {});
      }
      await tocar(find.text('Estándar'));
      await tocar(find.text('Jugar como invitado'));
      await tocar(find.text('Jugar con Doki'));
      final antes = estado.progreso.monedas;
      await tocar(find.textContaining('Regalo del día'));
      expect(estado.progreso.monedas, antes + monedasRegalo);
      expect(find.textContaining('Regalo del día: '), findsNothing);
      await tocar(find.bySemanticsLabel('Saludar al Gavilán Gris'));
      expect(find.text('«${frasesGavilan.first}»'), findsOneWidget);

      await tocar(find.text('Tienda'));
      // Probar no cobra ni guarda nada.
      Set<Prenda>? vestido() =>
          t.widget<HeroeVestido>(find.byType(HeroeVestido)).ropa;
      final monedas = estado.progreso.monedas;
      await tocar(find.text('Moño rosado'));
      expect(vestido(), {Prenda.lazo});
      await tocar(find.text('Quitar vista previa'));
      expect(vestido(), isNull);
      expect(find.text('Comprar'), findsNothing);
      await tocar(find.text('Moño rosado'));
      await tocar(find.text('Comprar'));
      await tocar(find.text('Ahora no'));
      expect(estado.progreso.monedas, monedas);
      expect(estado.progreso.ropa, isEmpty);
      await tocar(find.text('Comprar'));
      await tocar(find.text('Sí, comprar'));
      expect(estado.progreso.monedas, monedas - Prenda.lazo.precio);
      expect(estado.progreso.ropaDe(Heroe.doki), {Prenda.lazo});
      expect(find.text('Quitar vista previa'), findsNothing);

      // Tocar la prenda que tapaba la prueba la muestra, no la quita.
      Future<void> enLista(String texto, double paso) async {
        await t.scrollUntilVisible(
          find.textContaining(texto).hitTestable(),
          paso,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        await tocar(find.textContaining(texto).hitTestable());
      }

      await enLista('Gorrito de lana', 60);
      expect(vestido(), {Prenda.chullo});
      expect(t.getSize(find.byType(ListView).last).height, greaterThan(150));
      await enLista('Moño rosado', -60);
      expect(vestido(), isNull);
      expect(estado.progreso.ropaDe(Heroe.doki), {Prenda.lazo});

      // Inventario: girar, saludar, quitar y poner, y ver la mochila.
      await tocar(find.text('Inventario'));
      Vista? vista() => t.widget<HeroeVestido>(find.byType(HeroeVestido)).vista;
      expect(vista(), Vista.frente);
      await tocar(find.byTooltip('Girar a la derecha'));
      expect(vista(), Vista.derecha);
      await t.drag(find.byType(HeroeVestido), const Offset(-70, 0));
      await t.pumpAndSettle();
      expect(vista(), Vista.frente);
      await t.tap(find.byType(HeroeVestido));
      await t.pump();
      expect(find.text(Heroe.doki.frases.first), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      expect(find.byType(Globito), findsNothing);
      await tocar(find.text('Moño rosado'));
      expect(estado.progreso.ropaDe(Heroe.doki), isEmpty);
      await tocar(find.text('Moño rosado'));
      expect(estado.progreso.ropaDe(Heroe.doki), {Prenda.lazo});
      await tocar(find.widgetWithText(Tab, 'Mochila'));
      await enLista('Plumita', 300);
      await tocar(find.widgetWithText(TextButton, 'Tienda'));
      await tocar(find.widgetWithText(Tab, 'Poderes'));
      await tocar(find.textContaining('Huesito'));
      expect(estado.progreso.especiales[Especial.huesito], 1);
      await tocar(find.widgetWithText(Tab, 'Nombre'));
      await t.enterText(find.byType(TextField), 'Firulais');
      await tocar(find.textContaining('Cambiar por'));
      expect(estado.progreso.nombreDe(Heroe.doki), 'Firulais');
      await tocar(find.byTooltip('Atrás'));

      final ultimo = refugioDe(totalNiveles - 1).nombre;
      await tocar(find.text('Jugar: $ultimo'));
      await tocar(find.text('¡Empezar!'));
      final partida = t.widget<Escena>(find.byType(Escena)).partida;
      expect(partida.especiales, 1);
      partida
        ..animal = null
        ..estrellas = 2
        ..posicion = Direccion.abajo.desde(partida.puerta);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await t.pumpAndSettle();
      expect(find.text('Todos juntos otra vez'), findsOneWidget);
      expect(find.textContaining('Firulais, Violeta'), findsOneWidget);
      expect(find.textContaining('Soy daltónico'), findsOneWidget);
      await tocar(find.text('Continuar'));
      expect(find.text('¡Completaste la aventura!'), findsOneWidget);
      await tocar(find.text('Ir al mapa'));
      expect(find.text('Ver el cómic final'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  for (final (modo, letra, tamano) in [
    (ModoAcceso.estandar, 1.0, const Size(384, 800)),
    (ModoAcceso.suave, 2.0, const Size(384, 800)),
    (ModoAcceso.auditivo, 1.0, const Size(1280, 600)),
  ]) {
    testWidgets('sala por turnos y podio (${modo.name} x$letra)', (t) async {
      final estado = await _abrir(t, letra: letra, tamano: tamano);
      await estado.elegirModo(modo);
      await estado.entrar('Ana', '');
      await estado.crearSala();
      for (final (n, h) in [
        ('Luis', Heroe.violeta),
        ('Eva', Heroe.gallina),
        ('Leo', Heroe.gatito),
      ]) {
        await estado.agregarAmigo(n, h);
      }
      t
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const PantallaJuego(nivel: 0),
            ),
          );
      await t.pumpAndSettle();
      Future<void> tocar(String texto) async {
        await t.ensureVisible(find.text(texto));
        await t.pumpAndSettle();
        await t.tap(find.text(texto));
        await t.pumpAndSettle();
      }

      Future<void> ganar(int estrellas, int tiempo, Heroe heroe) async {
        final p = t.widget<Escena>(find.byType(Escena)).partida;
        expect(p.heroe, heroe);
        p
          ..animal = null
          ..dondeEspecial = null
          ..estrellas = estrellas
          ..tiempo = tiempo
          ..posicion = Direccion.abajo.desde(p.puerta);
        p.monedas.clear();
        p.tesoros.clear();
        p.objetos.clear();
        await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await t.pumpAndSettle();
      }

      await tocar('¡Empezar!');
      expect(find.text('Turno de Ana'), findsOneWidget);
      await ganar(1, 30000, Heroe.doki);
      await tocar('Soy Luis, ¡empezar!');
      await ganar(3, 50000, Heroe.violeta);
      await tocar('Soy Eva, ¡empezar!');
      await ganar(2, 40000, Heroe.gallina);
      await tocar('Soy Leo, ¡empezar!');
      await t.tap(find.byTooltip('Pausa'));
      await t.pumpAndSettle();
      // Solo el premio del primer rescate; el del podio aún no llega.
      final antes = estado.progreso.monedas;
      await tocar('Terminar mi turno');
      expect(find.text('Podio de la sala'), findsOneWidget);
      expect(estado.progreso.monedas, antes + 3 + 2);
      final puestos = t
          .widget<PantallaPodio>(find.byType(PantallaPodio))
          .puestos;
      expect(
        [for (final p in puestos) (p.resultado.jugador.nombre, p.bono)],
        [('Luis', 3), ('Eva', 2), ('Ana', 0), ('Leo', 0)],
      );
      expect(estado.records.de('Luis', 0)!.tiempo, 50000);
      await t.scrollUntilVisible(
        find.text('No terminó esta vez'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tocar('Siguiente refugio');
      await tocar('¡Empezar!');
      expect(find.text('Turno de Ana'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('se agrega un amigo desde la sala', (t) async {
    final estado = await _abrir(t);
    Future<void> tocar(Finder f) async {
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    await tocar(find.text('Estándar'));
    await tocar(find.text('Jugar como invitado'));
    await tocar(find.text('Sala con amigos'));
    await tocar(find.text('Crear sala'));
    await tocar(find.text('Agregar amigo'));
    await tocar(find.text('Agregar'));
    expect(find.text('Escribe su apodo.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Luis');
    await tocar(find.widgetWithText(ChoiceChip, 'Gatito Negro'));
    await tocar(find.text('Agregar'));
    expect(estado.sala!.jugadores.last.heroe, Heroe.gatito);
    await tocar(find.byTooltip('Quitar a Luis'));
    expect(estado.sala!.jugadores, hasLength(1));
  });

  testWidgets('el ingreso valida el correo', (t) async {
    await _abrir(t);
    await t.tap(find.text('Estándar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).last, 'sin-arroba');
    await t.ensureVisible(find.text('Entrar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    expect(find.text('Escribe un correo como ana@correo.com'), findsOneWidget);
    expect(find.text('Escribe un nombre o apodo'), findsOneWidget);
  });
}
