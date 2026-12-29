import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../estado/progreso.dart';
import '../modelos/podio.dart';
import '../modelos/tienda.dart';
import '../widgets/heroe_vestido.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';

/// Resultados de la sala al terminar un refugio. Devuelve 'siguiente', 'otra'
/// o 'mapa'. No tiene destellos: los escalones suben una vez, despacio, y en
/// Visual suave aparecen ya quietos.
class PantallaPodio extends StatefulWidget {
  const PantallaPodio({
    super.key,
    required this.refugio,
    required this.puestos,
    required this.haySiguiente,
    this.logros = const [],
  });

  final String refugio;
  final List<Puesto> puestos;
  final bool haySiguiente;
  final List<Logro> logros;

  @override
  State<PantallaPodio> createState() => _PantallaPodioState();
}

class _PantallaPodioState extends State<PantallaPodio> {
  late final _enPodio = [
    for (final p in widget.puestos)
      if (p.termino) p,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScope.leer(context).guia.decir(
        [
          'Podio de ${widget.refugio}.',
          for (final p in widget.puestos) _resumen(p),
          for (final l in widget.logros)
            'Logro: ${l.nombre}, más ${l.premio} monedas.',
        ].join(' '),
      );
    });
  }

  static String _resumen(Puesto p) {
    final nombre = p.resultado.jugador.nombre;
    if (!p.termino) return '$nombre no terminó esta vez.';
    return '${p.gano ? '¡Ganador! ' : ''}Lugar ${p.lugar}: $nombre, '
        '${p.resultado.marca!.hablada}'
        '${p.bono > 0 ? ', más ${p.bono} monedas de premio' : ''}.';
  }

  @override
  Widget build(BuildContext context) {
    void salir(String opcion) => Navigator.pop(context, opcion);
    final monedas = AppScope.of(context).progreso.monedas;
    return PantallaBase(
      titulo: 'Podio de la sala',
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              children: [
                Text(
                  widget.refugio,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_enPodio.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Esta vez nadie llegó a la puerta. ¡A intentarlo otra '
                      'vez!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18),
                    ),
                  )
                else
                  // La lista de abajo dice lo mismo a los lectores de pantalla.
                  ExcludeSemantics(child: _podio()),
                const SizedBox(height: 12),
                for (final p in widget.puestos) _fila(p),
                const SizedBox(height: 4),
                Text(
                  'Monedas en este dispositivo: $monedas',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (final l in widget.logros)
                  Text(
                    'Logro: ${l.nombre} (+${l.premio} monedas)',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                const SizedBox(height: 12),
                if (widget.haySiguiente) ...[
                  OutlinedButton(
                    onPressed: () => salir('otra'),
                    child: const Text('Revancha en este refugio'),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton(
                  onPressed: () => salir('mapa'),
                  child: const Text('Ir al mapa'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                autofocus: true,
                onPressed: () =>
                    salir(widget.haySiguiente ? 'siguiente' : 'otra'),
                child: Text(
                  widget.haySiguiente
                      ? 'Siguiente refugio'
                      : 'Revancha en este refugio',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// El primero al centro: 2.º, 1.º, 3.º y 4.º.
  Widget _podio() => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final i in const [1, 0, 2, 3])
              if (i < _enPodio.length) Expanded(child: _escalon(_enPodio[i])),
          ],
        ),
      ),
    ),
  );

  Widget _escalon(Puesto p) {
    final colores = Theme.of(context).colorScheme;
    final alto = const [104.0, 78.0, 58.0, 42.0][p.lugar - 1];
    final quieto = MediaQuery.disableAnimationsOf(context);
    final lado = p.gano ? 76.0 : 58.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (p.gano) ...[
            Icon(Icons.emoji_events, size: 34, color: colores.primary),
            const FittedBox(
              child: Text(
                '¡Ganador!',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ),
          ],
          SizedBox(height: lado * .36), // Lugar para los gorros.
          HeroeVestido(
            p.resultado.jugador.heroe,
            lado: lado,
            fase: p.lugar * .25,
          ),
          TweenAnimationBuilder(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: quieto
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, avance, hijo) =>
                SizedBox(height: alto * avance, child: hijo),
            child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.gano ? colores.primary : colores.primaryContainer,
                border: Border.all(color: colores.primary, width: 2),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${p.lugar}.º',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: p.gano
                        ? colores.onPrimary
                        : colores.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            p.resultado.jugador.nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _fila(Puesto p) {
    final colores = Theme.of(context).colorScheme;
    final r = p.resultado;
    final marca = r.marca;
    final halladas = r.monedas == 1 ? '1 moneda' : '${r.monedas} monedas';
    return Semantics(
      label: '${_resumen(p)} Encontró $halladas.',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: p.gano ? colores.primaryContainer : colores.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: p.gano ? colores.primary : colores.outline,
            width: p.gano ? 3 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    marca == null
                        ? r.jugador.nombre
                        : '${p.lugar}.º ${r.jugador.nombre}'
                              '${p.gano ? ' · ¡Ganador!' : ''}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    marca == null
                        ? 'No terminó esta vez'
                        : '${marca.puntos} pts · Tiempo ${marca.reloj}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (marca != null)
                    Text(
                      'Huevos y pollitos: ${r.tesoros} · Objetos: ${r.objetos}',
                      style: TextStyle(color: colores.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PixelSprite(spriteMoneda, lado: 24),
                    const SizedBox(width: 4),
                    Text(
                      '+${r.monedas}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                if (p.bono > 0)
                  Text(
                    'Premio +${p.bono}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: colores.primary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
