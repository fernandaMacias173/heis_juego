import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../juego/catalogo.dart';
import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../modelos/sala.dart';
import '../modelos/tienda.dart';
import '../servicios/sonido.dart';
import '../tema/movil.dart';
import '../widgets/estrellas.dart';
import '../widgets/jugar_juntos.dart';
import '../widgets/mapa_ecuador.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/tocable.dart';
import '../widgets/vivo.dart';
import 'pantalla_comic.dart';
import 'pantalla_guia.dart';
import 'pantalla_inventario.dart';
import 'pantalla_juego.dart';
import 'pantalla_podio.dart';
import 'pantalla_records.dart';
import 'pantalla_tienda.dart';

/// Pantalla 4: mapa por zonas, botón para continuar y refugios de la zona.
class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> {
  late final AppEstado _estado = AppScope.leer(context);
  late int _zona = _siguiente ~/ refugiosPorZona;

  /// Lo que acaba de decir el Gavilán, si lo tocaron.
  String? _frase;
  int _turno = 0;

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
      // Puede quedar debajo de una partida de la sala que ya empieza.
      if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
      _estado.guia.decir(
        'Mapa de Ecuador. Llevas ${_estado.progreso.total} de '
        '${totalNiveles * 3} estrellas. Sigue '
        '${refugioDe(_siguiente).nombre}, en ${zonaDe(_siguiente).nombre}.',
      );
    });
  }

  /// Tocar un número abre sus refugios; si está bloqueado, dice qué falta.
  Future<void> _elegirZona(int zona) async {
    setState(() {
      _zona = zona;
      _frase = null;
    });
    _estado.guia.tocar(Efecto.hojas);
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      '${zonas[zona].animal.saludo} ${zonas[zona].nombre}, ${zonas[zona].provincia}. '
      '${zonas[zona].historia}',
    );
    final primero = zona * refugiosPorZona;
    if (!_estado.progreso.abierto(primero)) {
      avisar(
        context,
        '${zonas[zona].nombre} está bloqueada. Primero completa '
        '${refugioDe(primero - 1).nombre} con al menos una estrella.',
      );
      return;
    }
    final nivel = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        title: Text(
          'Zona ${zona + 1}: ${zonas[zona].nombre}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Elige qué refugio jugar'),
              const SizedBox(height: 10),
              for (var i = 0; i < refugiosPorZona; i++)
                _filaRefugio(
                  primero + i,
                  _estado.progreso.abierto,
                  (n) => Navigator.pop(context, n),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
    if (nivel != null && mounted) await _jugar(nivel);
  }

  void _saludarGavilan() {
    setState(() => _frase = frasesGavilan[_turno++ % frasesGavilan.length]);
    _estado.guia.tocar(Efecto.gavilan);
    _estado.guia.vibrar(1);
    _estado.guia.decir('El Gavilán Gris dice: $_frase');
  }

  void _abrirRegalo() {
    _estado.abrirRegalo();
    _estado.guia.tocar(Efecto.moneda);
    _estado.guia.vibrar(3);
    avisar(context, '¡Regalo del día! +$monedasRegalo monedas.');
  }

  Future<void> _jugar(int nivel) async {
    // Quien no creó la sala no elige: jugarJuntos se lo explica.
    final invitado = _estado.juntos && !_estado.soyAnfitrion;
    if (!invitado && !_estado.progreso.abierto(nivel)) {
      _estado.guia.vibrar(1);
      avisar(
        context,
        'Primero completa ${refugioDe(nivel - 1).nombre} con al menos una '
        'estrella.',
      );
      return;
    }
    if (_estado.juntos) return jugarJuntos(context, nivel);
    _estado.guia.vibrar(2);
    await _abrir((_) => PantallaJuego(nivel: nivel));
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
            heroe: _estado.heroe,
            progreso: AppScope.of(context).progreso,
            zonaActual: _siguiente ~/ refugiosPorZona,
            zonaElegida: _zona,
            onZona: _elegirZona,
          );
          final apaisado = esApaisado(context);
          if (espacio.maxWidth >= 760 || apaisado) {
            return Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(apaisado ? 6 : 12),
                    // Acostado, el mapa usa todo el ancho y se desliza.
                    child: Center(
                      child: apaisado
                          ? SingleChildScrollView(child: mapa)
                          : mapa,
                    ),
                  ),
                ),
                SizedBox(
                  width: apaisado ? min(420, espacio.maxWidth * .45) : 420,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _panel(),
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: esMovil(context)
                ? const EdgeInsets.fromLTRB(8, 4, 8, 16)
                : const EdgeInsets.fromLTRB(12, 4, 12, 16),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: esMovil(context) ? 480 : 420,
                  ),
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

  /// Carreras de la sala en línea: las que me esperan y los podios.
  Widget _panelSala(Sala sala) {
    final colores = Theme.of(context).colorScheme;
    final yo = _estado.yo.id;
    final inicio = sala.inicio;
    final claves = {...sala.resultados.keys, ?inicio?.clave};
    bool jugada(String c) => sala.resultados[c]?.containsKey(yo) ?? false;
    // De cada refugio, solo la primera vuelta pendiente.
    bool espera(int nivel, int vuelta) => claves.any((c) {
      final otra = Sala.leerClave(c);
      return otra != null && otra.$1 == nivel && otra.$2 < vuelta && !jugada(c);
    });
    final carreras =
        [
          for (final clave in claves)
            if (Sala.leerClave(clave) case (final nivel, final vuelta))
              (
                clave: clave,
                nivel: nivel,
                vuelta: vuelta,
                meToca: !jugada(clave) && !espera(nivel, vuelta),
                jugada: jugada(clave),
              ),
        ].where((c) => c.meToca || c.jugada).toList()..sort((a, b) {
          if (a.meToca != b.meToca) return a.meToca ? -1 : 1;
          final porNivel = b.nivel.compareTo(a.nivel);
          return porNivel != 0 ? porNivel : b.vuelta.compareTo(a.vuelta);
        });
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colores.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colores.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Sala ${sala.codigo}',
            semanticsLabel: 'Sala ${sala.codigo.split('').join(', ')}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          Text(
            sala.jugadores.map((j) => j.nombre).join(', '),
            style: const TextStyle(fontSize: 16),
          ),
          if (carreras.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                !_estado.juntos
                    ? 'Jueguen el mismo refugio para armar el podio.'
                    : _estado.soyAnfitrion
                    ? 'Elige un refugio y empezarán a la vez.'
                    : 'La partida empezará sola.',
              ),
            ),
          for (final c in carreras.take(4)) ...[
            const SizedBox(height: 8),
            if (c.meToca)
              FilledButton.tonalIcon(
                onPressed: () => _abrir(
                  (_) => PantallaJuego(nivel: c.nivel, clave: c.clave),
                ),
                icon: const Icon(Icons.flag),
                label: Text('Te toca: ${_carrera(c.nivel, c.vuelta)}'),
              )
            else
              OutlinedButton.icon(
                onPressed: () => _abrir(
                  (_) => PantallaPodio(
                    refugio: _carrera(c.nivel, c.vuelta),
                    puestos: const [],
                    clave: c.clave,
                    soloVer: true,
                  ),
                ),
                icon: Icon(
                  sala.completa(c.clave)
                      ? Icons.emoji_events
                      : Icons.hourglass_top,
                ),
                label: Text('Podio: ${_carrera(c.nivel, c.vuelta)}'),
              ),
          ],
        ],
      ),
    );
  }

  static String _carrera(int nivel, int vuelta) =>
      '${refugioDe(nivel).nombre}${vuelta > 0 ? ' (vuelta ${vuelta + 1})' : ''}';

  Widget _panel() {
    final colores = Theme.of(context).colorScheme;
    final progreso = AppScope.of(context).progreso;
    final zona = zonas[_zona];
    final espero = _estado.juntos && !_estado.soyAnfitrion;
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
                Icon(
                  espero ? Icons.hourglass_top : Icons.play_arrow_rounded,
                  size: 40,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    espero
                        ? 'Espera a ${_estado.sala!.anfitrion.nombre}'
                        : '${_estado.juntos ? 'Jugar partida' : 'Jugar'}: '
                              '${refugioDe(_siguiente).nombre}',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (AppScope.of(context).sala case final sala? when sala.enLinea) ...[
          _panelSala(sala),
          const SizedBox(height: 10),
        ],
        if (_estado.regaloListo) ...[
          FilledButton.tonalIcon(
            onPressed: _abrirRegalo,
            icon: const Icon(Icons.card_giftcard),
            label: const Text('Regalo del día: +$monedasRegalo monedas'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
          onPressed: () => _abrir((_) => const PantallaTienda()),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.storefront),
              const SizedBox(width: 8),
              const Flexible(child: Text('Tienda')),
              const SizedBox(width: 14),
              const PixelSprite(spriteMoneda, lado: 26),
              const SizedBox(width: 4),
              Text(
                '${progreso.monedas}',
                semanticsLabel: 'Tienes ${progreso.monedas} monedas',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _botonExtra(
          Icons.backpack,
          'Inventario',
          (_) => const PantallaInventario(),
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
        if (progreso.estrellasDe(totalNiveles - 1) > 0) ...[
          const SizedBox(height: 10),
          _botonExtra(
            Icons.auto_stories,
            'Ver el cómic final',
            (_) => const PantallaComic(),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Tocable(
              etiqueta: 'Saludar a ${zona.animal.nombre}',
              onTap: () {
                _estado.guia.tocar(Efecto.objeto);
                avisar(context, zona.animal.saludo);
              },
              child: SpriteVivo(zona.animal.sprite, lado: 64),
            ),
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
          _filaRefugio(_zona * refugiosPorZona + i, progreso.abierto, _jugar),
        const SizedBox(height: 12),
        Row(
          children: [
            Tocable(
              etiqueta: 'Saludar al Gavilán Gris',
              onTap: _saludarGavilan,
              child: const SpriteVivo(Sprites.gavilan, lado: 56, fase: .5),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _frase == null ? zona.historia : '«$_frase»',
                style: const TextStyle(fontSize: 16),
              ),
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

  Future<void> _abrir(WidgetBuilder pantalla) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: pantalla));
  }

  Widget _botonExtra(IconData icono, String texto, WidgetBuilder pantalla) =>
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52)),
        onPressed: () => _abrir(pantalla),
        icon: Icon(icono),
        label: Text(texto),
      );

  Widget _filaRefugio(
    int nivel,
    bool Function(int) abierto,
    ValueChanged<int> alTocar,
  ) {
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
              onTap: () => alTocar(nivel),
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
