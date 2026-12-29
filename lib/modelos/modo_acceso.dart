import 'package:material_ui/material_ui.dart';

/// Modos de juego. Son una preferencia de ESTE dispositivo: nunca se envían a
/// la sala, así cada jugador conserva el suyo.
enum ModoAcceso {
  estandar(
    titulo: 'Estándar',
    detalle: 'Aventura normal (animaciones y sonido)',
    icono: Icons.sports_esports,
    voz: false,
    dobleToque: false,
    subtitulos: false,
    paredObligatoria: true,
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
    efectos: false,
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
    this.efectos = true,
    this.dobleToque = true,
    this.subtitulos = true,
    this.paredObligatoria = false,
    this.vibracionFuerte = false,
    this.altoContraste = false,
    this.ondas = false,
    this.sinAnimaciones = false,
    this.describePosicion = false,
  });

  final String titulo;
  final String detalle;
  final IconData icono;

  /// Si la voz y los efectos empiezan encendidos (se cambian en la barra).
  final bool voz;
  final bool efectos;

  /// El primer toque lee la opción y el segundo la confirma.
  final bool dobleToque;
  final bool subtitulos;

  /// El peligro que avanza está siempre activo; en los demás es opcional.
  final bool paredObligatoria;
  final bool vibracionFuerte;
  final bool altoContraste;

  /// Dibuja las pistas sonoras como ondas en el tablero.
  final bool ondas;
  final bool sinAnimaciones;

  /// Añade fila y columna a cada mensaje del minijuego.
  final bool describePosicion;
}
