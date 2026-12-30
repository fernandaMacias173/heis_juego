import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/modo_acceso.dart';
import '../tema/movil.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_ingreso.dart';

/// Pantalla 1. Estándar entra con un toque. En los modos accesibles el primer
/// toque lee y vibra, y el segundo confirma: así una persona ciega sin
/// TalkBack puede explorar.
class PantallaAccesibilidad extends StatefulWidget {
  const PantallaAccesibilidad({super.key});

  @override
  State<PantallaAccesibilidad> createState() => _PantallaAccesibilidadState();
}

class _PantallaAccesibilidadState extends State<PantallaAccesibilidad> {
  ModoAcceso? _elegido;

  static const _bienvenida =
      'Hola. El primer botón entra al juego normal. Los otros tres son de '
      'apoyo: toca una vez para escuchar y otra para entrar.';

  @override
  void initState() {
    super.initState();
    // Los navegadores bloquean la voz hasta el primer toque; en Android suena
    // apenas se abre la app.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.leer(context).guia.decir(_bienvenida);
    });
  }

  Future<void> _tocar(ModoAcceso modo) async {
    final estado = AppScope.leer(context);
    // Con TalkBack la exploración ya ocurrió: una sola activación basta.
    if (!modo.dobleToque || _elegido == modo || estado.guia.lectorPantalla) {
      estado.guia.vibrar(2);
      await estado.elegirModo(modo);
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const PantallaIngreso()));
      if (mounted) setState(() => _elegido = null);
      return;
    }
    setState(() => _elegido = modo);
    // Cada botón vibra distinto: tantos pulsos como su número de orden.
    estado.guia.vibrar(modo.index + 1);
    estado.guia.decir(
      '${modo.titulo}. ${modo.detalle}. Toca otra vez para entrar.',
      forzar: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return PantallaBase(
      titulo: '¿Cómo quieres jugar?',
      // Aún no se sabe qué necesita quien juega.
      siempreSubtitulos: true,
      child: LayoutBuilder(
        builder: (context, espacio) {
          // Los cuatro botones se reparten el alto disponible: en una columna
          // o, si la ventana es ancha y baja, en dos. Solo con letra muy
          // grande crecen más y la lista se desplaza.
          final columnas =
              esApaisado(context) ||
                  espacio.maxWidth >= 600 && espacio.maxHeight < 400
              ? 2
              : 1;
          final filas = ModoAcceso.values.length ~/ columnas;
          final alto = max(
            68.0,
            (espacio.maxHeight - 12 - 8 * (filas - 1)) / filas,
          );
          Widget boton(ModoAcceso modo) => ConstrainedBox(
            constraints: BoxConstraints(minHeight: alto),
            child: TarjetaOpcion(
              titulo: modo.titulo,
              detalle: _elegido == modo
                  ? 'Toca otra vez para entrar'
                  : modo.detalle,
              elegida: _elegido == modo,
              lateral: Icon(
                modo.icono,
                size: min(52, alto * .5),
                color: colores.primary,
              ),
              onTap: () => _tocar(modo),
            ),
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
            children: [
              for (var f = 0; f < filas; f++)
                Padding(
                  padding: EdgeInsets.only(top: f == 0 ? 0 : 8),
                  child: Row(
                    children: [
                      for (var c = 0; c < columnas; c++) ...[
                        if (c > 0) const SizedBox(width: 8),
                        Expanded(
                          child: boton(ModoAcceso.values[f * columnas + c]),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
