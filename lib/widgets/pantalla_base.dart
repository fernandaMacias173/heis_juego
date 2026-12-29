import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';

/// Marco común: título, botón de voz y barra de subtítulos.
class PantallaBase extends StatelessWidget {
  const PantallaBase({
    super.key,
    required this.titulo,
    required this.child,
    this.anchoMaximo = 720,
  });

  final String titulo;
  final Widget child;
  final double anchoMaximo;

  @override
  Widget build(BuildContext context) {
    final guia = AppScope.of(context).guia;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          ValueListenableBuilder(
            valueListenable: guia.vozActiva,
            builder: (context, activa, _) => IconButton(
              iconSize: 30,
              tooltip: activa ? 'Desactivar voz' : 'Activar voz',
              onPressed: guia.alternarVoz,
              icon: Icon(activa ? Icons.volume_up : Icons.volume_off),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: anchoMaximo),
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: const _Subtitulos(),
    );
  }
}

/// Muestra por escrito todo lo que dice la voz. Al ser región viva, TalkBack
/// y los lectores web también leen cada cambio.
class _Subtitulos extends StatelessWidget {
  const _Subtitulos();

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final colores = Theme.of(context).colorScheme;
    final grande = estado.modo.ondas;
    return ValueListenableBuilder(
      valueListenable: estado.guia.subtitulo,
      builder: (context, texto, _) => Material(
        color: colores.primaryContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  grande ? Icons.graphic_eq : Icons.closed_caption,
                  color: colores.onPrimaryContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  // Con letra muy grande el texto se desplaza en vez de tapar
                  // el resto de la pantalla.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .2,
                    ),
                    child: SingleChildScrollView(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          texto,
                          style: TextStyle(
                            color: colores.onPrimaryContainer,
                            fontSize: grande ? 20 : 16,
                            fontWeight: FontWeight.w600,
                          ),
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
    );
  }
}
