import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'pixel_sprite.dart';

/// Da vida a cualquier widget: respira y se balancea despacio. Con las
/// animaciones reducidas (Visual suave) lo deja quieto.
class Vivo extends StatefulWidget {
  const Vivo({
    super.key,
    required this.child,
    this.fase = 0,
    this.balanceo = .03,
    this.respiro = .035,
  });

  final Widget child;

  /// Desfase de 0 a 1 para que no se muevan todos a la vez.
  final double fase;
  final double balanceo;
  final double respiro;

  @override
  State<Vivo> createState() => _VivoState();
}

class _VivoState extends State<Vivo> with SingleTickerProviderStateMixin {
  late final _ciclo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ciclo.stop();
    } else if (!_ciclo.isAnimating) {
      _ciclo.repeat();
    }
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ciclo,
        child: widget.child,
        builder: (context, child) {
          final onda = sin((_ciclo.value + widget.fase) * 2 * pi);
          return Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.rotationZ(onda * widget.balanceo)
              ..scaleByDouble(
                1 - onda * widget.respiro / 2,
                1 + onda * widget.respiro,
                1,
                1,
              ),
            child: child,
          );
        },
      ),
    );
  }
}

/// Sprite animado, listo para usar en cualquier pantalla.
class SpriteVivo extends StatelessWidget {
  const SpriteVivo(this.ruta, {super.key, this.lado = 48, this.fase = 0});

  final String ruta;
  final double lado;
  final double fase;

  @override
  Widget build(BuildContext context) => Vivo(
    fase: fase,
    child: PixelSprite(ruta, lado: lado),
  );
}
