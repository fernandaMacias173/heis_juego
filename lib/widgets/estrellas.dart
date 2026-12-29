import 'package:material_ui/material_ui.dart';

/// Tres estrellas; la ganada se distingue por estar rellena, no solo por color.
class Estrellas extends StatelessWidget {
  const Estrellas(this.logradas, {super.key, this.lado = 22});

  final int logradas;
  final double lado;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Semantics(
      label: '$logradas de 3 estrellas',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                i < logradas ? Icons.star_rounded : Icons.star_outline_rounded,
                size: lado,
                color: i < logradas
                    ? (colores.brightness == Brightness.dark
                          ? colores.primary
                          : const Color(0xFFC77700))
                    : colores.outline,
              ),
          ],
        ),
      ),
    );
  }
}
