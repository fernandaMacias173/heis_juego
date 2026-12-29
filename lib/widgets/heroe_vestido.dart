import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import 'pixel_sprite.dart';
import 'vivo.dart';

/// Un héroe con la ropa que lleva puesta, animado.
class HeroeVestido extends StatelessWidget {
  const HeroeVestido(this.heroe, {super.key, this.lado = 48, this.fase = 0});

  final Heroe heroe;
  final double lado;
  final double fase;

  @override
  Widget build(BuildContext context) {
    final ropa = AppScope.of(context).progreso.ropaDe(heroe);
    final u = lado / 48;
    return Vivo(
      fase: fase,
      child: SizedBox.square(
        dimension: lado,
        child: Stack(
          clipBehavior: Clip.none, // Los gorros sobresalen un poco.
          children: [
            PixelSprite(heroe.sprite, lado: lado),
            for (final p in ropa)
              if (p.lugar(heroe) case (final x, final y, final tam))
                Positioned(
                  left: x * u,
                  top: y * u,
                  child: PixelSprite(p.sprite, lado: tam * u),
                ),
          ],
        ),
      ),
    );
  }
}
