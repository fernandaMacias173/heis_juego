import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/main.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/servicios/guia_service.dart';
import 'package:heis_juego/servicios/sala_service.dart';
import 'package:heis_juego/servicios/sonido.dart';
import 'package:heis_juego/widgets/tarjeta_opcion.dart';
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
