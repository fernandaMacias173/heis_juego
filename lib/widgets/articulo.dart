import 'package:material_ui/material_ui.dart';

import '../modelos/tienda.dart';
import 'pixel_sprite.dart';

/// Moneda con su cantidad.
class Precio extends StatelessWidget {
  const Precio(this.cantidad, {super.key, this.grande = false});

  final int cantidad;
  final bool grande;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PixelSprite(spriteMoneda, lado: grande ? 32 : 26),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          '$cantidad',
          semanticsLabel: cantidad == 1 ? '1 moneda' : '$cantidad monedas',
          style: TextStyle(
            fontSize: grande ? 24 : 19,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ],
  );
}

/// Fila de la tienda o del inventario.
class Articulo extends StatelessWidget {
  const Articulo({
    super.key,
    required this.sprite,
    required this.nombre,
    required this.detalle,
    required this.marcado,
    required this.lateral,
    required this.onTap,
    this.apagado = false,
  });

  final String sprite;
  final String nombre;
  final String detalle;
  final bool marcado;
  final Widget lateral;
  final VoidCallback onTap;

  /// Dibujo atenuado: todavía no se tiene ninguno.
  final bool apagado;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            color: colores.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: marcado ? colores.primary : colores.outline,
                width: marcado ? 3 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Opacity(
                      opacity: apagado ? .4 : 1,
                      child: PixelSprite(sprite, lado: 56),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombre,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(detalle, style: const TextStyle(fontSize: 15)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    lateral,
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
