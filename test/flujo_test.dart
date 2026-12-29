import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/main.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/servicios/guia_service.dart';
import 'package:heis_juego/servicios/sala_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Recorre las pantallas en cada modo. Cualquier desborde de diseño o
/// excepción hace fallar la prueba.
Future<void> _recorrer(
  WidgetTester tester,
  ModoAcceso modo, {
  required Size tamano,
  double letra = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = tamano;
  tester.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final estado = AppEstado(guia: GuiaService(), salas: SalaLocalService());
  await tester.pumpWidget(HeisApp(estado: estado));
  await tester.pumpAndSettle();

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
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
  }

  // Primer toque: solo lee. Segundo: entra.
  await tocar(find.text(modo.titulo));
  expect(find.text('Toca otra vez para entrar'), findsOneWidget);
  await tocar(find.text(modo.titulo));
  expect(estado.modo, modo);

  await tocar(find.text('Jugar como invitado'));
  await tocar(find.text('Sala con amigos'));
  await tocar(find.text('Crear sala'));
  expect(find.text(estado.sala!.codigo), findsOneWidget);
  await tocar(find.text('Gatito Negro'));
  expect(estado.sala!.jugadores.single.heroe.name, 'gatito');

  await tocar(find.text('Jugar con Gatito Negro'));
  await tocar(find.text('Manabí'));
  expect(find.text('El riachuelo'), findsOneWidget);
  await tocar(find.byTooltip('Arriba'));
  await tocar(find.text('¿Dónde estoy?'));
  expect(estado.guia.subtitulo.value, contains('Fila 6, columna 1'));
  expect(tester.takeException(), isNull);
}

void main() {
  for (final modo in ModoAcceso.values) {
    testWidgets('flujo completo en modo ${modo.name} (Galaxy A13)', (t) async {
      await _recorrer(t, modo, tamano: const Size(384, 800));
    });
  }

  testWidgets('no se desborda con letra al doble', (t) async {
    await _recorrer(
      t,
      ModoAcceso.auditivo,
      tamano: const Size(384, 800),
      letra: 2,
    );
  });

  testWidgets('flujo en ventana de Chrome', (t) async {
    await _recorrer(t, ModoAcceso.estandar, tamano: const Size(1280, 720));
  });

  testWidgets('el ingreso valida el correo', (t) async {
    SharedPreferences.setMockInitialValues({});
    final estado = AppEstado(guia: GuiaService(), salas: SalaLocalService());
    await t.pumpWidget(HeisApp(estado: estado));
    await t.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text('Estándar'));
      await t.pumpAndSettle();
    }
    await t.enterText(find.byType(TextFormField).last, 'sin-arroba');
    await t.ensureVisible(find.text('Entrar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    expect(find.text('Escribe un correo como ana@correo.com'), findsOneWidget);
    expect(find.text('Escribe un nombre o apodo'), findsOneWidget);
  });
}
