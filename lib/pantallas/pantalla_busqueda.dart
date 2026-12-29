import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../juego/busqueda.dart';
import '../modelos/heroe.dart';
import '../widgets/formas_calor.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/tablero.dart';

/// Minijuego de Manabí: tres refugios del Gavilán Gris, el último en cueva.
class PantallaBusqueda extends StatefulWidget {
  const PantallaBusqueda({super.key, this.azar});

  /// Permite fijar el escondite en las pruebas.
  final Random? azar;

  @override
  State<PantallaBusqueda> createState() => _PantallaBusquedaState();
}

class _PantallaBusquedaState extends State<PantallaBusqueda> {
  late final AppEstado _estado = AppScope.leer(context);
  int _indice = 0;
  late Busqueda _juego = _nuevoJuego();
  bool _visionAnimal = false;

  Busqueda _nuevoJuego() => Busqueda(
    nivel: nivelesManabi[_indice],
    heroe: _estado.heroe,
    azar: widget.azar,
  );

  bool get _puedeVerDeNoche =>
      _juego.nivel.esCueva && _juego.heroe.visionAnimal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _presentar());
  }

  void _presentar() {
    _estado.guia.decir(
      '${_juego.nivel.nombre}. ${_juego.nivel.descripcion} '
      '${_puedeVerDeNoche ? 'Puedes activar la visión animal. ' : ''}'
      '${_estado.modo.describePosicion ? _juego.describir() : ''}',
    );
  }

  /// Ejecuta una jugada y la comunica por todos los canales a la vez.
  void _jugada(String Function() accion) {
    if (_juego.encontrado) return;
    final antes = _juego.posicion;
    late String mensaje;
    setState(() => mensaje = accion());
    final seMovio = _juego.posicion != antes;

    if (_juego.encontrado) {
      _estado.guia.vibrar(5);
      _celebrar();
      return;
    }
    // Un pulso corto si no avanzó; si avanzó, más pulsos cuanto más cerca.
    _estado.guia.vibrar(seMovio ? _juego.calor.intensidad : 1);
    _estado.guia.decir(
      seMovio && _estado.modo.describePosicion
          ? '$mensaje ${_juego.textoPosicion}'
          : mensaje,
    );
  }

  void _mover(Direccion d) => _jugada(() => _juego.mover(d));
  void _habilidad() => _jugada(_juego.usarHabilidad);
  void _dondeEstoy() => _estado.guia.decir(_juego.describir());

  void _alternarVision() {
    setState(() => _visionAnimal = !_visionAnimal);
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      _visionAnimal ? 'Visión animal activada.' : 'Visión animal desactivada.',
    );
  }

  Future<void> _celebrar() async {
    final nivel = _juego.nivel;
    final esUltimo = _indice == nivelesManabi.length - 1;
    _estado.guia.decir(
      '¡Encontraste ${nivel.hallazgo}! El Gavilán Gris dice: '
      '${nivel.disculpa}${esUltimo ? ' ¡Completaste Manabí!' : ''}',
    );
    final seguir = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        actionsOverflowButtonSpacing: 12,
        title: Text('¡Encontraste ${nivel.hallazgo}!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelSprite(nivel.sprite, lado: 120),
            const SizedBox(height: 16),
            Row(
              children: [
                const PixelSprite(Sprites.gavilan, lado: 56),
                const SizedBox(width: 12),
                Expanded(child: Text('Gavilán Gris: «${nivel.disculpa}»')),
              ],
            ),
            if (esUltimo)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text(
                  '¡Completaste Manabí!',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
          ],
        ),
        actions: [
          if (!esUltimo)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Siguiente refugio'),
            ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver al mapa'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (seguir != true) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _indice++;
      _juego = _nuevoJuego();
      _visionAnimal = false;
    });
    _presentar();
  }

  @override
  Widget build(BuildContext context) {
    final modo = _estado.modo;
    return CallbackShortcuts(
      // Teclado en Chrome: flechas, H (habilidad), D (dónde estoy).
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            _mover(Direccion.arriba),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            _mover(Direccion.abajo),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _mover(Direccion.izquierda),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _mover(Direccion.derecha),
        const SingleActivator(LogicalKeyboardKey.keyH): _habilidad,
        const SingleActivator(LogicalKeyboardKey.keyD): _dondeEstoy,
      },
      child: Focus(
        autofocus: true,
        child: PantallaBase(
          titulo: _juego.nivel.nombre,
          anchoMaximo: 960,
          child: LayoutBuilder(
            builder: (context, espacio) {
              final ancho = espacio.maxWidth >= 720;
              // En vertical el tablero cede espacio para que los controles
              // queden a la vista; si aun así no caben, se desplaza.
              final lado = ancho
                  ? min(espacio.maxHeight - 32, 520.0)
                  : min(espacio.maxWidth - 24, espacio.maxHeight - 330);
              final tablero = SizedBox(
                width: max(240, lado),
                child: Tablero(
                  juego: _juego,
                  contraste: modo.altoContraste,
                  visionAnimal: _visionAnimal,
                  ondas: modo.ondas,
                  onDireccion: _mover,
                ),
              );
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: ancho
                      ? Row(
                          children: [
                            tablero,
                            const SizedBox(width: 24),
                            Expanded(child: _panel()),
                          ],
                        )
                      : Column(
                          children: [
                            MedidorCalor(_juego.calor),
                            const SizedBox(height: 8),
                            tablero,
                            const SizedBox(height: 12),
                            _controles(),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _panel() => Column(
    children: [
      MedidorCalor(_juego.calor),
      const SizedBox(height: 24),
      _controles(),
    ],
  );

  Widget _controles() => Column(
    children: [
      Row(
        children: [
          _Flechas(onDireccion: _mover),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: _habilidad,
                  child: Text(
                    '${_juego.heroe.habilidad} (${_juego.usos})',
                    semanticsLabel:
                        '${_juego.heroe.habilidad}. ${_juego.heroe.efecto}. '
                        'Quedan ${_juego.usos} usos',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _dondeEstoy,
                  child: const Text(
                    '¿Dónde estoy?',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      if (_puedeVerDeNoche)
        SwitchListTile(
          title: const Text('Visión animal'),
          secondary: const Icon(Icons.visibility),
          value: _visionAnimal,
          onChanged: (_) => _alternarVision(),
        ),
    ],
  );
}

/// Cruceta con botones de 60 px.
class _Flechas extends StatelessWidget {
  const _Flechas({required this.onDireccion});

  final ValueChanged<Direccion> onDireccion;

  Widget _boton(Direccion d, IconData icono, String nombre) => SizedBox.square(
    dimension: 60,
    child: IconButton.filled(
      iconSize: 34,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tooltip: nombre,
      onPressed: () => onDireccion(d),
      icon: Icon(icono),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _boton(Direccion.arriba, Icons.arrow_upward, 'Arriba'),
      Row(
        children: [
          _boton(Direccion.izquierda, Icons.arrow_back, 'Izquierda'),
          const SizedBox(width: 60),
          _boton(Direccion.derecha, Icons.arrow_forward, 'Derecha'),
        ],
      ),
      _boton(Direccion.abajo, Icons.arrow_downward, 'Abajo'),
    ],
  );
}
