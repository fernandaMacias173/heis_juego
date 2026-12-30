import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../servicios/guia_service.dart';
import '../tema/movil.dart';

/// Comunica un aviso que no puede perderse: por la guía y, si el modo no
/// muestra subtítulos, también en un mensaje breve en pantalla.
/// Con [corto] se lee [texto] entero, pero en pantalla solo sale lo esencial.
void avisar(BuildContext context, String texto, {String? corto}) {
  final estado = AppScope.leer(context);
  estado.guia.decir(texto);
  if (estado.modo.subtitulos) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2600),
        content: Text(
          corto ?? texto,
          textScaler: MediaQuery.textScalerOf(context)
              .clamp(maxScaleFactor: 1.5),
        ),
      ),
    );
}

/// Marco común: título, botones de voz y efectos, y subtítulos si el modo los
/// usa.
class PantallaBase extends StatelessWidget {
  const PantallaBase({
    super.key,
    required this.titulo,
    required this.child,
    this.anchoMaximo = 720,
    this.siempreSubtitulos = false,
    this.subtitulosFijos = false,
    this.acciones = const [],
    this.sinBarra = false,
  });

  final String titulo;
  final Widget child;
  final double anchoMaximo;
  final bool siempreSubtitulos;

  /// Reserva siempre dos líneas, para que el tablero no cambie de tamaño.
  final bool subtitulosFijos;
  final List<Widget> acciones;

  /// Quita la barra de título; la pantalla debe mostrar [botonesGuia].
  final bool sinBarra;

  /// Botones de efectos y voz.
  static List<Widget> botonesGuia(GuiaService guia) => [
    ValueListenableBuilder(
      valueListenable: guia.efectosActivos,
      builder: (context, activos, _) => IconButton(
        tooltip: activos ? 'Desactivar efectos' : 'Activar efectos',
        onPressed: guia.alternarEfectos,
        icon: Icon(activos ? Icons.music_note : Icons.music_off),
      ),
    ),
    ValueListenableBuilder(
      valueListenable: guia.vozActiva,
      builder: (context, activa, _) => IconButton(
        tooltip: activa ? 'Desactivar voz' : 'Activar voz',
        onPressed: guia.alternarVoz,
        icon: Icon(activa ? Icons.volume_up : Icons.volume_off),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final guia = estado.guia;
    final movil = esMovil(context);
    final visibles =
        siempreSubtitulos || estado.modo.subtitulos || guia.lectorPantalla;
    return Scaffold(
      appBar: sinBarra
          ? null
          : AppBar(
              toolbarHeight: movil && MediaQuery.sizeOf(context).height >= 600
                  ? 60
                  : 52,
              titleSpacing: movil && Navigator.canPop(context) ? 4 : 12,
              title: Text(
                titulo,
                maxLines: movil ? 2 : null,
                style: TextStyle(
                  fontSize: movil ? 19 : 21,
                  height: movil ? 1.15 : null,
                  fontWeight: FontWeight.w800,
                ),
              ),
              actions: [
                ...acciones,
                ...botonesGuia(guia),
                const SizedBox(width: 4),
              ],
            ),
      body: SafeArea(
        bottom: !visibles,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: anchoMaximo),
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: visibles
          ? _Subtitulos(fijos: subtitulosFijos)
          : ValueListenableBuilder(
              // Invisible, pero los lectores web siguen recibiendo los avisos.
              valueListenable: guia.subtitulo,
              builder: (context, texto, _) => Semantics(
                liveRegion: true,
                label: texto,
                child: const SizedBox(height: 1, width: double.infinity),
              ),
            ),
    );
  }
}

/// Muestra por escrito todo lo que dice la voz. Al ser región viva, TalkBack
/// y los lectores web también leen cada cambio.
class _Subtitulos extends StatelessWidget {
  const _Subtitulos({required this.fijos});

  final bool fijos;

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final colores = Theme.of(context).colorScheme;
    final grande = estado.modo.ondas;
    // En un teléfono acostado o muy pequeño el alto vale mucho.
    final bajo = esMovil(context) && MediaQuery.sizeOf(context).height < 600;
    final letra = grande ? (bajo ? 17.0 : 20.0) : 16.0;
    final dosLineas = MediaQuery.textScalerOf(context).scale(letra) * 1.45 * 2;
    return ValueListenableBuilder(
      valueListenable: estado.guia.subtitulo,
      builder: (context, texto, _) => Material(
        color: colores.primaryContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: bajo ? 4 : 10,
            ),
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
                    constraints: fijos
                        ? BoxConstraints.tightFor(height: dosLineas)
                        : BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * .2,
                          ),
                    child: SingleChildScrollView(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          texto,
                          style: TextStyle(
                            color: colores.onPrimaryContainer,
                            height: 1.4,
                            fontSize: letra,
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
