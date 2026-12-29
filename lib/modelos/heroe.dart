const _carpeta = 'assets/images/personajes';

/// Rutas de los sprites que no son héroes.
abstract final class Sprites {
  static const gavilan = '$_carpeta/gavilan.png';
  static const pollito = '$_carpeta/pollito.png';
  static const huevo = '$_carpeta/huevo.png';
}

enum Heroe {
  doki(
    nombre: 'Doki',
    historia:
        'Perrito leal de pañoleta azul y lengua lila con manchitas. '
        'Lo huele todo, menos el agua de baño.',
    habilidad: 'Gran olfato',
    efecto: 'Señala hacia dónde caminar',
    visionAnimal: true,
  ),
  violeta(
    nombre: 'Violeta',
    historia:
        'Periquita del Pacífico que llegó de Santo Domingo. Ama las '
        'manzanas y las semillitas, y le gana a Doki (dice ella).',
    habilidad: 'Salto planeador',
    efecto: 'Vuela dos casillas sobre agua u obstáculos',
  ),
  gallina(
    nombre: 'Mamá Valiente',
    historia:
        'Gallina tierna y decidida. Recorre todo Ecuador buscando a sus '
        'pollitos y huevos.',
    habilidad: 'Cacareo',
    efecto: 'Le responden a cuántos pasos están',
  ),
  gatito(
    nombre: 'Gatito Negro',
    historia:
        'Travieso y curioso. Sus ojos amarillos ven muy bien en las '
        'cuevas.',
    habilidad: 'Zarpazo Dash',
    efecto: 'Avanza hasta tres casillas y rompe un obstáculo',
    visionAnimal: true,
  );

  const Heroe({
    required this.nombre,
    required this.historia,
    required this.habilidad,
    required this.efecto,
    this.visionAnimal = false,
  });

  final String nombre;
  final String historia;
  final String habilidad;
  final String efecto;

  /// Puede activar la vista nocturna en las cuevas.
  final bool visionAnimal;

  /// Deja plumas al caminar en vez de polvo.
  bool get tienePlumas => this == violeta || this == gallina;

  String get sprite => '$_carpeta/$name.png';
}
