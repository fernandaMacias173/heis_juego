import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import '../modelos/tienda.dart';
import 'pixel_sprite.dart';
import 'vivo.dart';

/// Un héroe con la ropa que lleva puesta, animado.
class HeroeVestido extends StatelessWidget {
  const HeroeVestido(
    this.heroe, {
    super.key,
    this.lado = 48,
    this.fase = 0,
    this.vista,
    this.ropa,
  });

  final Heroe heroe;
  final double lado;
  final double fase;

  /// Si no se indica, la misma con la que aparece en el juego.
  final Vista? vista;

  /// Para probar ropa; si no se indica, la que lleva puesta.
  final Set<Prenda>? ropa;

  @override
  Widget build(BuildContext context) {
    final puesta = ropa ?? AppScope.of(context).progreso.ropaDe(heroe);
    final v = vista ?? heroe.vistaNatural;
    final u = lado / 48;
    return Vivo(
      fase: fase,
      child: Transform.flip(
        flipX: v == Vista.izquierda,
        child: SizedBox.square(
          dimension: lado,
          child: Stack(
            clipBehavior: Clip.none, // Los gorros sobresalen un poco.
            children: [
              PixelSprite(heroe.spriteDe(v), lado: lado),
              for (final p in puesta)
                if (p.lugar(heroe, v) case (final x, final y, final tam))
                  Positioned(
                    left: x * u,
                    top: y * u,
                    child: v == Vista.espalda
                        ? ClipRect(
                            child: Align(
                              alignment: Alignment.topCenter,
                              heightFactor: p.altoPorDetras,
                              child: PixelSprite(p.sprite, lado: tam * u),
                            ),
                          )
                        : PixelSprite(p.sprite, lado: tam * u),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
