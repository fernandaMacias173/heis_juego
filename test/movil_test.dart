import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heis_juego/estado/app_estado.dart';
import 'package:heis_juego/juego/catalogo.dart';
import 'package:heis_juego/main.dart';
import 'package:heis_juego/modelos/modo_acceso.dart';
import 'package:heis_juego/pantallas/pantalla_inventario.dart';
import 'package:heis_juego/pantallas/pantalla_juego.dart';
import 'package:heis_juego/pantallas/pantalla_mapa.dart';
import 'package:heis_juego/pantallas/pantalla_seleccion.dart';
import 'package:heis_juego/pantallas/pantalla_tienda.dart';
import 'package:heis_juego/servicios/guia_service.dart';
import 'package:heis_juego/servicios/sala_service.dart';
import 'package:heis_juego/servicios/sonido.dart';
import 'package:heis_juego/tema/movil.dart';
import 'package:heis_juego/widgets/mapa_ecuador.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abre la app con las primeras [completos] partidas ganadas.
Future<NavigatorState> _abrir(
  WidgetTester t,
  Size tamano, {
  int completos = 0,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = tamano;
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final estado = AppEstado(
    guia: GuiaService(sonido: SonidoMudo()),
    salas: SalaLocalService(),
  );
  await estado.elegirModo(ModoAcceso.estandar);
  for (var n = 0; n < completos; n++) {
    await estado.guardarResultado(n, 2, {}, {});
  }
  await t.pumpWidget(HeisApp(estado: estado));
  await t.pumpAndSettle();
  return t.state<NavigatorState>(find.byType(Navigator).first);
}

Future<void> _ver(WidgetTester t, NavigatorState nav, Widget pantalla) async {
  nav.push(MaterialPageRoute<void>(builder: (_) => pantalla));
  await t.pumpAndSettle();
}

/// Punto de la pantalla donde está el número de la zona.
Offset _numero(WidgetTester t, int zona) {
  final mapa = t.getRect(find.byType(MapaEcuador));
  return mapa.topLeft +
      Offset(
        (zonas[zona].lon + 81.3) / 6.4 * mapa.width,
        (1.7 - zonas[zona].lat) / 7 * mapa.height,
      );
}

void main() {
  for (final (nombre, plataforma, tamano) in const [
    ('móvil', TargetPlatform.android, Size(384, 800)),
    ('escritorio', TargetPlatform.windows, Size(1366, 650)),
  ]) {
    testWidgets('$nombre: cada número abierto lleva a sus refugios', (t) async {
      debugDefaultTargetPlatformOverride = plataforma;
      final nav = await _abrir(t, tamano, completos: 12);
      await _ver(t, nav, const PantallaMapa());
      // Zonas 1 a 5 abiertas, en el centro y en las orillas del número.
      for (var z = 0; z < 5; z++) {
        for (final d in const [Offset.zero, Offset(12, -12), Offset(-12, 12)]) {
          await t.tapAt(_numero(t, z) + d);
          await t.pumpAndSettle();
          expect(find.textContaining('Zona ${z + 1}:'), findsOneWidget);
          await t.tap(find.text('Cerrar'));
          await t.pumpAndSettle();
        }
      }
      // Bloqueada: explica, no abre.
      await t.tapAt(_numero(t, 8));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Zona 9:'), findsNothing);
      expect(find.textContaining('está bloqueada'), findsWidgets);
      await t.pumpAndSettle(const Duration(seconds: 1));
      // Volver a jugar el primero.
      await t.tapAt(_numero(t, 0));
      await t.pumpAndSettle();
      await t.tap(find.text(refugioDe(0).nombre).last);
      await t.pumpAndSettle();
      expect(find.byType(PantallaJuego), findsOneWidget);
      expect(find.text('¡Empezar!'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final tamano in const [
    Size(384, 784),
    Size(360, 640),
    Size(320, 568),
    Size(832, 360),
    Size(667, 375),
    Size(568, 320),
  ]) {
    testWidgets('teléfono $tamano: sin desbordes y botones de 48 dp', (
      t,
    ) async {
      final nav = await _abrir(t, tamano, completos: 4);
      Future<void> revisar(Widget pantalla) async {
        await _ver(t, nav, pantalla);
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        expect(t.takeException(), isNull);
      }

      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      for (final p in const [
        PantallaSeleccion(),
        PantallaMapa(),
        PantallaTienda(),
        PantallaInventario(),
      ]) {
        await revisar(p);
        nav.pop();
        await t.pumpAndSettle();
      }
      await revisar(PantallaJuego(nivel: 2, azar: Random(1)));
      await t.tap(find.text('¡Empezar!'));
      await t.pumpAndSettle();
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      // La cruceta entera queda a la vista, sin deslizar.
      final abajo = t.getRect(find.byTooltip('Abajo'));
      expect(abajo.bottom, lessThanOrEqualTo(tamano.height));
      expect(abajo.width, greaterThanOrEqualTo(48));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('una ventana pequeña de computadora no es móvil', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await _abrir(t, const Size(500, 560));
    expect(esMovil(t.element(find.byType(Scaffold))), isFalse);
    debugDefaultTargetPlatformOverride = null;
  });
}
