import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../juego/catalogo.dart';
import '../widgets/cuenta_atras.dart';
import 'pantalla_juego.dart';
import 'pantalla_mapa.dart';

/// Marcas para volver a estas pantallas. Van en `arguments` y no en `name`
/// porque en web el nombre cambiaría la dirección de la página.
const rutaSeleccion = RouteSettings(arguments: #seleccion);
const rutaMapa = RouteSettings(arguments: #mapa);

/// Envuelve la primera pantalla, que nunca se cierra. Cuando el creador de la
/// sala da la salida, abre la partida esté donde esté este jugador.
class EscuchaSala extends StatefulWidget {
  const EscuchaSala({super.key, required this.child});

  final Widget child;

  @override
  State<EscuchaSala> createState() => _EscuchaSalaState();
}

class _EscuchaSalaState extends State<EscuchaSala> {
  late final AppEstado _estado = AppScope.leer(context);

  @override
  void initState() {
    super.initState();
    _estado.salida.addListener(_salir);
  }

  @override
  void dispose() {
    _estado.salida.removeListener(_salir);
    super.dispose();
  }

  void _salir() {
    final inicio = _estado.salida.value;
    final sala = _estado.sala;
    if (inicio == null || sala == null || !mounted) return;
    // A quien sigue jugando no se le quita su partida.
    if (_estado.avisoEnPartida case final avisar?) {
      avisar(
        '${sala.anfitrion.nombre} empezó ${refugioDe(inicio.nivel).nombre}. '
        'Termina y búscalo en el mapa.',
      );
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    FocusManager.instance.primaryFocus?.unfocus();
    final cuenta = CuentaAtras();
    final nav = Navigator.of(context);
    var enMapa = false;
    nav.popUntil((r) {
      enMapa = r.settings.arguments == rutaMapa.arguments;
      return enMapa ||
          r.settings.arguments == rutaSeleccion.arguments ||
          r.isFirst;
    });
    if (!enMapa) {
      nav.push(
        PageRouteBuilder<void>(
          settings: rutaMapa,
          transitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => const PantallaMapa(),
        ),
      );
    }
    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaJuego(
          nivel: inicio.nivel,
          clave: inicio.clave,
          cuenta: cuenta,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
