import 'heroe.dart';

const _carpeta = 'assets/images/personajes';
const spriteMoneda = '$_carpeta/moneda.png';

/// Objeto especial de cada héroe. Se encuentra en los refugios o se compra.
enum Especial {
  huesito(
    Heroe.doki,
    'Huesito',
    'Súper olfato',
    'marca en el tablero lo que está escondido y el huevo más cercano',
  ),
  pluma(
    Heroe.violeta,
    'Plumita',
    'Vuelo alto',
    'sobrevuela todas las rocas o el agua que tenga delante',
  ),
  cascaron(
    Heroe.gallina,
    'Cascarón',
    'Empujón valiente',
    'pone un escudo y empuja al animal si está cerca',
  ),
  garrita(
    Heroe.gatito,
    'Garrita',
    'Rompepiedras',
    'rompe todas las piedras que lo rodean',
  );

  const Especial(this.heroe, this.nombre, this.poder, this.efecto);

  final Heroe heroe;
  final String nombre;
  final String poder;
  final String efecto;

  static const precio = 4;

  String get sprite => '$_carpeta/$name.png';

  static Especial de(Heroe heroe) => values.firstWhere((e) => e.heroe == heroe);
}

/// Ropa. Se compra una vez y sirve para los cuatro héroes; cada uno puede
/// llevar una prenda en la cabeza y otra en el cuello.
enum Prenda {
  lazo('Moño rosado', 5, enCabeza: true),
  panuelo('Pañuelo rojo', 5, enCabeza: false),
  bufanda('Bufanda', 6, enCabeza: false),
  chullo('Gorrito de lana', 8, enCabeza: true),
  collar('Collar de flores', 8, enCabeza: false),
  sombrero('Sombrero de paja toquilla', 10, enCabeza: true),
  corona('Corona', 15, enCabeza: true);

  const Prenda(this.nombre, this.precio, {required this.enCabeza});

  final String nombre;
  final int precio;
  final bool enCabeza;

  String get sprite => '$_carpeta/$name.png';

  /// Por detrás no se ven las puntas que cuelgan adelante: solo esta parte
  /// del dibujo, de arriba hacia abajo.
  double get altoPorDetras => switch (this) {
    bufanda => 21 / 48,
    panuelo => 17 / 48,
    _ => 1,
  };

  /// Dónde va sobre el sprite de 48x48 de [heroe]: izquierda, arriba y lado.
  /// La vista izquierda es la derecha en espejo.
  (double, double, double) lugar(Heroe heroe, [Vista? vista]) {
    final v = vista ?? heroe.vistaNatural;
    final deLado = v == Vista.derecha || v == Vista.izquierda;
    final (x, y, escala) = switch ((heroe, enCabeza)) {
      (Heroe.doki, true) when deLado => (22.0, 9.0, .9),
      (Heroe.doki, false) when deLado => (25.0, 28.0, .75),
      (Heroe.gatito, true) when deLado => (24.0, 10.0, .68),
      (Heroe.gatito, false) when deLado => (24.0, 28.0, .75),
      (Heroe.violeta, true) when !deLado => (24.0, 5.0, .85),
      (Heroe.violeta, false) when !deLado => (24.0, 23.0, .8),
      (Heroe.gallina, true) when !deLado => (24.0, 6.0, .85),
      (Heroe.gallina, false) when !deLado => (24.0, 24.0, .7),
      (Heroe.doki, true) => (24.0, 9.0, 1.0),
      (Heroe.doki, false) => (24.0, 28.0, 1.0),
      (Heroe.violeta, true) => (28.0, 8.0, .75),
      (Heroe.violeta, false) => (27.0, 22.0, .8),
      (Heroe.gallina, true) => (30.0, 9.0, .62),
      (Heroe.gallina, false) => (31.0, 22.0, .7),
      (Heroe.gatito, true) => (24.0, 11.0, .72),
      (Heroe.gatito, false) => (24.0, 28.0, .95),
    };
    // En el dibujo, el borde del gorro está a 30 y el del cuello a 12.
    final ancla = enCabeza ? 30 : 12;
    return (x - 24 * escala, y - ancla * escala, 48 * escala);
  }
}

const precioNombre = 5;
const monedasRegalo = 3;
const largoNombre = 12;
