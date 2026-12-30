import 'package:material_ui/material_ui.dart';

import '../tema/movil.dart';

/// Tarjeta grande seleccionable. La selección se marca con borde grueso e
/// ícono, no solo con color.
class TarjetaOpcion extends StatelessWidget {
  const TarjetaOpcion({
    super.key,
    required this.titulo,
    required this.detalle,
    required this.lateral,
    required this.elegida,
    required this.onTap,
    this.extra,
  });

  final String titulo;
  final String detalle;

  /// Texto destacado bajo el detalle.
  final String? extra;
  final Widget lateral;
  final bool elegida;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: elegida,
        child: Material(
          color: elegida ? colores.primaryContainer : colores.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: elegida ? colores.primary : colores.outline,
              width: elegida ? 4 : 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  lateral,
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: colores.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detalle,
                          style: TextStyle(
                            fontSize: 15,
                            color: colores.onSurfaceVariant,
                          ),
                        ),
                        if (extra != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              extra!,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: colores.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (elegida) ...[
                    if (esMovil(context)) const SizedBox(width: 6),
                    Icon(Icons.check_circle, size: 30, color: colores.primary),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
