import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/modo_acceso.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_ingreso.dart';

/// Pantalla 1. El primer toque lee y vibra; el segundo confirma. Así una
/// persona ciega sin TalkBack puede explorar sin entrar por error.
class PantallaAccesibilidad extends StatefulWidget {
  const PantallaAccesibilidad({super.key});

  @override
  State<PantallaAccesibilidad> createState() => _PantallaAccesibilidadState();
}

class _PantallaAccesibilidadState extends State<PantallaAccesibilidad> {
  ModoAcceso? _elegido;

  static const _bienvenida =
      'Hola. Elige cómo quieres jugar. La pantalla tiene cuatro botones '
      'grandes, uno debajo de otro. Toca uno para escucharlo y tócalo otra '
      'vez para entrar.';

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
    if (_elegido == modo || estado.guia.lectorPantalla) {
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return PantallaBase(
      titulo: '¿Cómo quieres jugar?',
      child: LayoutBuilder(
        builder: (context, espacio) {
          // Los cuatro botones se reparten la pantalla; con letra muy grande
          // crecen y la lista se desplaza.
          final alto = max(112.0, (espacio.maxHeight - 28 - 36) / 4);
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              for (final modo in ModoAcceso.values) ...[
                if (modo.index > 0) const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: alto),
                  child: TarjetaOpcion(
                    titulo: modo.titulo,
                    detalle: modo.detalle,
                    extra: _elegido == modo
                        ? 'Toca otra vez para entrar'
                        : null,
                    elegida: _elegido == modo,
                    lateral: Icon(modo.icono, size: 52, color: colores.primary),
                    onTap: () => _tocar(modo),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
