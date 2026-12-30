import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Da un saltito al tocarlo. En Visual suave responde sin moverse.
class Tocable extends StatefulWidget {
  const Tocable({
    super.key,
    required this.child,
    required this.onTap,
    this.etiqueta,
  });

  final Widget child;
  final VoidCallback onTap;

  /// Nombre para lectores de pantalla, si el hijo no tiene texto.
  final String? etiqueta;

  @override
  State<Tocable> createState() => TocableState();
}

class TocableState extends State<Tocable> with SingleTickerProviderStateMixin {
  late final _salto = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void dispose() {
    _salto.dispose();
    super.dispose();
  }

  /// Salta y avisa, como si lo hubieran tocado.
  void tocar() {
    if (!MediaQuery.disableAnimationsOf(context)) _salto.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.etiqueta,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: tocar,
      child: AnimatedBuilder(
        animation: _salto,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, -sin(_salto.value * pi) * 12),
          child: Transform.rotate(
            angle: sin(_salto.value * 2 * pi) * .12,
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Globito de diálogo.
class Globito extends StatelessWidget {
  const Globito(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF10142B), width: 2),
    ),
    child: Text(
      texto,
      textAlign: TextAlign.center,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      style: const TextStyle(
        color: Color(0xFF10142B),
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
