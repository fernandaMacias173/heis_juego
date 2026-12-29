import 'package:material_ui/material_ui.dart';

/// Modos de accesibilidad. Son una preferencia de ESTE dispositivo: nunca se
/// envían a la sala, así cada jugador conserva el suyo.
enum ModoAcceso {
  estandar(
    titulo: 'Estándar',
    detalle: 'Imágenes y voz',
    icono: Icons.sports_esports,
  ),
  visual(
    titulo: 'Apoyo visual',
    detalle: 'Para personas ciegas: voz guía, vibración fuerte y TalkBack',
    icono: Icons.record_voice_over,
    vibracionFuerte: true,
    altoContraste: true,
    describePosicion: true,
  ),
  auditivo(
    titulo: 'Apoyo auditivo',
    detalle: 'Para personas sordas: subtítulos grandes, ondas y vibración',
    icono: Icons.closed_caption,
    voz: false,
    vibracionFuerte: true,
    ondas: true,
  ),
  suave(
    titulo: 'Visual suave',
    detalle: 'Daltonismo y epilepsia: alto contraste, formas y sin destellos',
    icono: Icons.category,
    altoContraste: true,
    sinAnimaciones: true,
  );

  const ModoAcceso({
    required this.titulo,
    required this.detalle,
    required this.icono,
    this.voz = true,
    this.vibracionFuerte = false,
    this.altoContraste = false,
    this.ondas = false,
    this.sinAnimaciones = false,
    this.describePosicion = false,
  });

  final String titulo;
  final String detalle;
  final IconData icono;

  /// Si la voz empieza encendida (se puede cambiar en cualquier pantalla).
  final bool voz;
  final bool vibracionFuerte;
  final bool altoContraste;

  /// Dibuja las pistas sonoras como ondas en el tablero.
  final bool ondas;
  final bool sinAnimaciones;

  /// Añade fila y columna a cada mensaje del minijuego.
  final bool describePosicion;
}
