import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'heroe_vestido.dart';
import '../modelos/heroe.dart';

/// Cuenta de salida: 4 es «¡Prepárate!», luego 3, 2, 1, y en 0 se juega.
///
/// Empieza al recibir el aviso de la sala, no al dibujarse la pantalla: así un
/// teléfono lento no sale más tarde.
class CuentaAtras extends ValueNotifier<int> {
  CuentaAtras() : super(4) {
    _reloj = Timer.periodic(const Duration(seconds: 1), (reloj) {
      if (value == 1) reloj.cancel();
      value--;
    });
  }

  late final Timer _reloj;

  @override
  void dispose() {
    _reloj.cancel();
    super.dispose();
  }
}

/// Tapa la partida mientras corre la cuenta. Sin animación ni destellos.
class PanelCuenta extends StatelessWidget {
  const PanelCuenta({
    super.key,
    required this.numero,
    required this.refugio,
    required this.jugadores,
    required this.heroe,
  });

  final int numero;
  final String refugio;
  final String jugadores;
  final Heroe heroe;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Material(
      color: colores.surface,
      child: SafeArea(
        // La voz ya lo dice completo.
        child: ExcludeSemantics(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 320,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        refugio,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        jugadores,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 44), // Lugar para los gorros.
                      HeroeVestido(heroe, lado: 96),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 120,
                        child: Center(
                          child: FittedBox(
                            child: Text(
                              numero > 3 ? '¡Prepárate!' : '$numero',
                              style: TextStyle(
                                fontSize: numero > 3 ? 44 : 104,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                color: colores.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
