import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import '../modelos/tienda.dart';
import '../tema/movil.dart';
import '../servicios/sonido.dart';
import 'articulo.dart';
import 'heroe_vestido.dart';
import 'tocable.dart';

/// El héroe elegido en grande, con su nombre y sus monedas. Gira con los
/// botones o deslizando el dedo, y al tocarlo salta y saluda.
class PersonajeInteractivo extends StatefulWidget {
  const PersonajeInteractivo({super.key, this.prueba});

  /// Prenda que se está probando sin comprarla.
  final Prenda? prueba;

  @override
  State<PersonajeInteractivo> createState() => _PersonajeInteractivoState();
}

class _PersonajeInteractivoState extends State<PersonajeInteractivo> {
  /// En teléfonos con poco alto, más pequeño para dejar sitio a la lista.
  double get _lado =>
      esMovil(context) && MediaQuery.sizeOf(context).height < 700 ? 104 : 144;

  /// Cuánto hay que deslizar para girar un lado.
  static const _pasoDeslizar = 45.0;

  late final AppEstado _estado = AppScope.leer(context);
  var _vista = Vista.frente;
  double _deslizado = 0;
  int _giros = 0;
  int _saludos = 0;
  String? _frase;
  Timer? _borrarFrase;

  @override
  void dispose() {
    _borrarFrase?.cancel();
    super.dispose();
  }

  void _girar(int pasos) {
    setState(() {
      _vista = _vista.girar(pasos);
      _giros++;
    });
    _estado.guia.tocar(Efecto.hojas);
    _estado.guia.vibrar(1);
    final nombre = _estado.progreso.nombreDe(_estado.heroe);
    _estado.guia.decir('$nombre, ${_vista.nombre}.');
  }

  void _deslizar(DragUpdateDetails d) {
    _deslizado += d.delta.dx;
    if (_deslizado.abs() < _pasoDeslizar) return;
    _girar(_deslizado > 0 ? 1 : -1);
    _deslizado = 0;
  }

  void _saludar() {
    final frases = _estado.heroe.frases;
    setState(() => _frase = frases[_saludos++ % frases.length]);
    _borrarFrase?.cancel();
    _borrarFrase = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _frase = null);
    });
    _estado.guia.tocar(Efecto.objeto);
    _estado.guia.vibrar(1);
    _estado.guia.decir(_frase!);
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final heroe = estado.heroe;
    final nombre = estado.progreso.nombreDe(heroe);
    final prueba = widget.prueba;
    final quieto = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 6),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                // Los lectores de pantalla usan los botones de girar.
                excludeFromSemantics: true,
                onHorizontalDragStart: (_) => _deslizado = 0,
                onHorizontalDragUpdate: _deslizar,
                child: Tocable(
                  etiqueta: 'Saludar a $nombre',
                  onTap: _saludar,
                  child: Padding(
                    // Espacio para los gorros.
                    padding: const EdgeInsets.only(top: 50),
                    child: TweenAnimationBuilder(
                      key: ValueKey(_giros),
                      tween: Tween(begin: _giros == 0 ? 1.0 : .35, end: 1.0),
                      duration: quieto
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      builder: (_, ancho, hijo) =>
                          Transform.scale(scaleX: ancho, child: hijo),
                      child: HeroeVestido(
                        heroe,
                        lado: _lado,
                        vista: _vista,
                        ropa: prueba == null
                            ? null
                            : estado.progreso.probando(heroe, prueba),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.5),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Precio(estado.progreso.monedas, grande: true),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Girar a la izquierda',
                          onPressed: () => _girar(-1),
                          icon: const Icon(Icons.rotate_left),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Girar a la derecha',
                          onPressed: () => _girar(1),
                          icon: const Icon(Icons.rotate_right),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Encima de todo, para no mover nada al aparecer.
          if (_frase != null)
            Positioned(
              left: _lado - 10,
              right: 0,
              top: 4,
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Globito(_frase!),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Personaje arriba y contenido debajo; en pantallas anchas, uno al lado del
/// otro para que la lista tenga más alto.
class ConPersonaje extends StatelessWidget {
  const ConPersonaje({super.key, required this.child, this.prueba});

  final Prenda? prueba;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, espacio) {
      final personaje = PersonajeInteractivo(prueba: prueba);
      return espacio.maxWidth >= 600 || esApaisado(context)
          ? Row(
              children: [
                SizedBox(
                  width: min(310, espacio.maxWidth * .5),
                  child: SingleChildScrollView(child: personaje),
                ),
                Expanded(child: child),
              ],
            )
          : Column(
              children: [
                personaje,
                Expanded(child: child),
              ],
            );
    },
  );
}
