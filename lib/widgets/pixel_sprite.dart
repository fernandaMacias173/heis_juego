import 'package:material_ui/material_ui.dart';

/// Sprite de 48x48 ampliado sin suavizado para conservar el pixel art.
/// Es decorativo: el nombre siempre aparece como texto junto a él.
class PixelSprite extends StatelessWidget {
  const PixelSprite(this.ruta, {super.key, this.lado = 48});

  final String ruta;
  final double lado;

  @override
  Widget build(BuildContext context) => Image.asset(
    ruta,
    width: lado,
    height: lado,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.none,
    excludeFromSemantics: true,
  );
}
