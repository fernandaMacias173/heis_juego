const _carpeta = 'assets/images/personajes';

/// Rutas de los sprites que no son héroes.
abstract final class Sprites {
  static const gavilan = '$_carpeta/gavilan.png';
  static const pollito = '$_carpeta/pollito.png';
  static const huevo = '$_carpeta/huevo.png';
}

/// Lo que responde el Gavilán Gris cuando lo tocan.
const frasesGavilan = [
  '¿Eso es gris o es gris clarito?',
  'Yo solo buscaba piedritas bonitas.',
  '¿Me ayudas a recordar dónde dejé mi colección?',
  '¡Cosquillas no, que se me caen las plumas!',
  'Juro que esa piedrita dijo «pío».',
];

/// Lados desde los que se puede ver a un héroe, en el orden en que gira.
enum Vista {
  frente('de frente'),
  derecha('de lado, mirando a la derecha'),
  espalda('de espaldas'),
  izquierda('de lado, mirando a la izquierda');

  const Vista(this.nombre);

  final String nombre;

  Vista girar(int pasos) => values[(index + pasos) % values.length];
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

  /// Lo que dice en su globito cuando algo le alegra.
  String get grito => switch (this) {
    doki => '¡Guau!',
    violeta => '¡Prrr!',
    gallina => '¡Cocó!',
    gatito => '¡Miau!',
  };

  /// Lo que cuenta cuando lo tocan en la tienda o el inventario.
  List<String> get frases => switch (this) {
    doki => ['¡Guau! ¡Hola!', '¿Eso huele a huesito?', '¡Rasca aquí!'],
    violeta => ['¡Prrr! ¡Hola!', '¿Tienes manzana?', '¡Mira mis alas!'],
    gallina => ['¡Cocó! ¡Hola!', '¿Y mis pollitos?', '¡Soy valiente!'],
    gatito => ['¡Miau! ¡Hola!', 'Yo no rompí nada.', '¡Prrr, prrr!'],
  };

  /// Sprite del juego: Doki y Gatito están de frente; las aves, de lado.
  String get sprite => '$_carpeta/$name.png';

  Vista get vistaNatural => switch (this) {
    doki || gatito => Vista.frente,
    violeta || gallina => Vista.derecha,
  };

  /// La izquierda usa el dibujo de la derecha, que se pinta en espejo.
  String spriteDe(Vista vista) {
    final lado = vista == Vista.izquierda ? Vista.derecha : vista;
    if (lado == vistaNatural) return sprite;
    final sufijo = lado == Vista.derecha ? 'lado' : lado.name;
    return '$_carpeta/${name}_$sufijo.png';
  }
}
