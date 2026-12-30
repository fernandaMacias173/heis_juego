import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../servicios/sala_service.dart';
import 'pantalla_base.dart';

/// Pide la salida para toda la sala. La partida se abre sola en cada teléfono,
/// también en este, cuando la sala lo confirma (ver EscuchaSala).
Future<void> jugarJuntos(BuildContext context, int nivel) async {
  final estado = AppScope.leer(context);
  final sala = estado.sala!;
  if (!estado.soyAnfitrion) {
    estado.guia.vibrar(1);
    avisar(
      context,
      '${sala.anfitrion.nombre} elige el refugio. La partida empezará sola en '
      'tu teléfono.',
    );
    return;
  }
  final inicio = sala.inicio;
  final jugando = [
    if (inicio != null)
      for (final j in sala.faltan(inicio.clave))
        if (j.id != estado.yo.id) j.nombre,
  ].join(', ');
  if (jugando.isNotEmpty) {
    final pregunta = 'Aún no termina la partida anterior: $jugando.';
    estado.guia.decir('$pregunta ¿Empezar otra?');
    final seguir = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('¿Empezar otra partida?'),
        content: Text(pregunta, style: const TextStyle(fontSize: 17)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Esperar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Empezar'),
          ),
        ],
      ),
    );
    if (seguir != true || !context.mounted) return;
  }
  estado.guia.vibrar(2);
  avisar(context, 'Avisando a la sala…');
  try {
    await estado.iniciarCarrera(nivel);
  } on SalaException catch (e) {
    estado.guia.vibrar(3);
    if (context.mounted) avisar(context, e.mensaje);
  }
}
