import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../juego/catalogo.dart';
import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../widgets/estrellas.dart';
import '../widgets/mapa_ecuador.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/vivo.dart';
import 'pantalla_guia.dart';
import 'pantalla_juego.dart';
import 'pantalla_records.dart';

/// Pantalla 4: mapa por zonas, botón para continuar y refugios de la zona.
class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> {
  late final AppEstado _estado = AppScope.leer(context);
  late int _zona = _siguiente ~/ refugiosPorZona;

  /// Primer nivel sin estrellas; con todo completo, el último.
  int get _siguiente {
    for (var n = 0; n < totalNiveles; n++) {
      if (_estado.progreso.estrellasDe(n) == 0) return n;
    }
    return totalNiveles - 1;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _estado.guia.decir(
        'Mapa de Ecuador. Llevas ${_estado.progreso.total} de '
        '${totalNiveles * 3} estrellas. Sigue '
        '${refugioDe(_siguiente).nombre}, en ${zonaDe(_siguiente).nombre}.',
      );
    });
  }

  void _elegirZona(int zona) {
    setState(() => _zona = zona);
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      '${zonas[zona].nombre}, ${zonas[zona].provincia}. '
      '${zonas[zona].historia}',
    );
  }

  Future<void> _jugar(int nivel) async {
    if (!_estado.progreso.abierto(nivel)) {
      _estado.guia.vibrar(1);
      avisar(
        context,
        'Primero completa ${refugioDe(nivel - 1).nombre} con al menos una '
        'estrella.',
      );
      return;
    }
    _estado.guia.vibrar(2);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaJuego(nivel: nivel)),
    );
    if (mounted) setState(() => _zona = _siguiente ~/ refugiosPorZona);
  }

  @override
  Widget build(BuildContext context) {
    return PantallaBase(
      titulo: 'Mapa de Ecuador',
      anchoMaximo: 1000,
      child: LayoutBuilder(
        builder: (context, espacio) {
          final mapa = MapaEcuador(
            contraste: _estado.modo.altoContraste,
            heroe: _estado.heroe.sprite,
            progreso: AppScope.of(context).progreso,
            zonaActual: _siguiente ~/ refugiosPorZona,
            zonaElegida: _zona,
            onZona: _elegirZona,
          );
          if (espacio.maxWidth >= 760) {
            return Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Center(child: mapa),
                  ),
                ),
                SizedBox(
                  width: 420,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _panel(),
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: mapa,
                ),
              ),
              const SizedBox(height: 10),
              _panel(),
            ],
          );
        },
      ),
    );
  }

  Widget _panel() {
    final colores = Theme.of(context).colorScheme;
    final progreso = AppScope.of(context).progreso;
    final zona = zonas[_zona];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Vivo(
          balanceo: 0,
          respiro: .03,
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 72)),
            onPressed: () => _jugar(_siguiente),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_arrow_rounded, size: 40),
                const SizedBox(width: 8),
                Flexible(child: Text('Jugar: ${refugioDe(_siguiente).nombre}')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _botonExtra(
                Icons.menu_book,
                'Guía',
                (_) => PantallaGuia(animal: zona.animal),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _botonExtra(
                Icons.emoji_events,
                'Récords',
                (_) => const PantallaRecords(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            SpriteVivo(zona.animal.sprite, lado: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      zona.nombre,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '${zona.region.nombre} · ${zona.provincia}',
                    style: TextStyle(
                      fontSize: 15,
                      color: colores.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < refugiosPorZona; i++)
          _filaRefugio(_zona * refugiosPorZona + i, progreso.abierto),
        const SizedBox(height: 12),
        Row(
          children: [
            const SpriteVivo(Sprites.gavilan, lado: 56, fase: .5),
            const SizedBox(width: 12),
            Expanded(
              child: Text(zona.historia, style: const TextStyle(fontSize: 16)),
            ),
          ],
        ),
        if (!_estado.modo.paredObligatoria)
          SwitchListTile(
            contentPadding: const EdgeInsets.only(top: 8),
            title: const Text('Peligro que avanza'),
            subtitle: const Text('Más emoción: hay que moverse a tiempo'),
            value: AppScope.of(context).pared,
            onChanged: (v) {
              _estado.cambiarPared(v);
              _estado.guia.decir(
                'Peligro que avanza ${v ? 'activado' : 'desactivado'}.',
              );
            },
          ),
      ],
    );
  }

  Widget _botonExtra(IconData icono, String texto, WidgetBuilder pantalla) =>
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
        onPressed: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: pantalla)),
        icon: Icon(icono),
        label: Text(texto),
      );

  Widget _filaRefugio(int nivel, bool Function(int) abierto) {
    final colores = Theme.of(context).colorScheme;
    final libre = abierto(nivel);
    final refugio = refugioDe(nivel);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          label: libre ? null : 'Bloqueado',
          child: Material(
            color: colores.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: nivel == _siguiente ? colores.primary : colores.outline,
                width: nivel == _siguiente ? 3 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _jugar(nivel),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      libre
                          ? switch (refugio.tipo) {
                              TipoRefugio.sendero => Icons.hiking,
                              TipoRefugio.quebrada => Icons.water,
                              TipoRefugio.cueva => Icons.dark_mode,
                            }
                          : Icons.lock,
                      size: 30,
                      color: libre ? colores.primary : colores.outline,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        refugio.nombre,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Estrellas(_estado.progreso.estrellasDe(nivel)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
