import 'package:material_ui/material_ui.dart';

const _carpeta = 'assets/images/personajes';

/// Una región define el ambiente: obstáculos y peligro que avanza. Sus colores
/// están en tema/paleta.dart.
enum Region {
  costa(
    'Costa',
    Icons.waves,
    obstaculo: 'una roca',
    peligro: 'El agua',
    aviso: '¡El agua va a subir!',
  ),
  sierra(
    'Sierra',
    Icons.terrain,
    obstaculo: 'una roca nevada',
    peligro: 'La avalancha',
    aviso: '¡La avalancha se acerca!',
  ),
  amazonia(
    'Amazonía',
    Icons.forest,
    obstaculo: 'un árbol',
    peligro: 'La lluvia oscura',
    aviso: '¡La lluvia oscura avanza!',
  );

  const Region(
    this.nombre,
    this.icono, {
    required this.obstaculo,
    required this.peligro,
    required this.aviso,
  });

  final String nombre;
  final IconData icono;
  final String obstaculo;
  final String peligro;
  final String aviso;
}

/// Fauna local que cuida su espacio. No es villana ni ayuda al Gavilán.
enum Animal {
  serpiente(
    'la serpiente',
    'cuida su orilla del río',
    debilidad: Objeto.aji,
    porQueDebil: 'Huele el aire con la lengua, y el picante la confunde.',
    inmune: Objeto.mora,
    porQueInmune: 'Es tan flexible que rodea el escudo.',
  ),
  murcielago(
    'el murciélago',
    'cuida sus platanales',
    debilidad: Objeto.pescado,
    porQueDebil: 'Se guía por el eco: la onda se lo desordena.',
    inmune: Objeto.mora,
    porQueInmune: 'Come frutas: la mora le parece un regalo.',
  ),
  cangrejo(
    'el cangrejo',
    'cuida su pedacito de playa',
    debilidad: Objeto.mora,
    porQueDebil: 'Sus pinzas rebotan en el escudo y pierde el equilibrio.',
    inmune: Objeto.pescado,
    porQueInmune: 'Vive entre las olas: una onda más no lo mueve.',
  ),
  zorro(
    'el zorro andino',
    'cuida su madriguera',
    debilidad: Objeto.aji,
    porQueDebil: 'Tiene un olfato finísimo y el picante lo marea.',
    inmune: Objeto.mora,
    porQueInmune: 'También come frutos del páramo: la mora le encanta.',
  ),
  condor(
    'el cóndor',
    'cuida su nido',
    debilidad: Objeto.pescado,
    porQueDebil: 'Planea sobre el aire, y la onda se lo revuelve.',
    inmune: Objeto.aji,
    porQueInmune: 'Las aves no sienten el picante del ají.',
  ),
  conejo(
    'el conejo de páramo',
    'cuida sus pajonales',
    debilidad: Objeto.pescado,
    porQueDebil: 'Con esas orejas, la onda le suena fortísima.',
    inmune: Objeto.mora,
    porQueInmune: 'Es una planta más de su menú.',
  ),
  mono(
    'el mono machín',
    'cuida sus frutas',
    debilidad: Objeto.aji,
    porQueDebil: 'Se lo come por curioso y el picante lo marea.',
    inmune: Objeto.mora,
    porQueInmune: 'Es su fruta favorita.',
  ),
  tucan(
    'el tucán',
    'cuida su árbol',
    debilidad: Objeto.mora,
    porQueDebil: 'Su pico enorme rebota en el escudo.',
    inmune: Objeto.aji,
    porQueInmune: 'Las aves no sienten el picante del ají.',
  ),
  jaguar(
    'el jaguar',
    'cuida su territorio',
    debilidad: Objeto.mora,
    porQueDebil: 'Salta con tanta fuerza que rebota en el escudo.',
    inmune: Objeto.pescado,
    porQueInmune: 'Nada y pesca muy bien: el pescado es su merienda.',
  );

  const Animal(
    this.nombre,
    this.motivo, {
    required this.debilidad,
    required this.porQueDebil,
    required this.inmune,
    required this.porQueInmune,
  });

  /// Con artículo, para usarlo dentro de una frase.
  final String nombre;
  final String motivo;

  /// Lo marea el doble de tiempo.
  final Objeto debilidad;
  final String porQueDebil;

  /// No le hace nada.
  final Objeto inmune;
  final String porQueInmune;

  /// Su saludo al tocarlo en el mapa.
  String get saludo => switch (this) {
    serpiente => '¡Sss, sss!',
    murcielago => '¡Iii, iii!',
    cangrejo => '¡Clac, clac!',
    zorro => '¡Auuu!',
    condor => '¡Fiuuu!',
    conejo => '¡Tap, tap!',
    mono => '¡Uh, uh, ah!',
    tucan => '¡Croc, croc!',
    jaguar => '¡Grrr!',
  };

  String get nombreInicial => nombre[0].toUpperCase() + nombre.substring(1);
  String get sprite => '$_carpeta/$name.png';
}

/// Objetos escondidos. Se guardan y se usan cuando el jugador quiera.
enum Objeto {
  pescado('Pescado', 'Onda de choque', 'marea al animal si está cerca'),
  aji('Ají', 'Impulso', 'avanza tres casillas y marea lo que cruce'),
  mora('Mora', 'Escudo', 'protege de un golpe y marea a quien lo dé');

  const Objeto(this.nombre, this.poder, this.efecto);

  final String nombre;
  final String poder;
  final String efecto;

  String get sprite => '$_carpeta/$name.png';
}

/// Premio por las 3 estrellas; vale para el siguiente refugio.
enum Ventaja {
  habilidad('Dos usos más de tu habilidad', Icons.auto_awesome),
  tiempo('Más tiempo antes del peligro', Icons.hourglass_bottom),
  energia('Un corazón más', Icons.favorite);

  const Ventaja(this.texto, this.icono);

  final String texto;
  final IconData icono;
}

enum TipoRefugio { sendero, quebrada, cueva }

/// Un nivel: solo datos. El motor (juego/partida.dart) es el mismo para todos.
class Refugio {
  const Refugio(this.tipo, this.nombre, this.disculpa, this.mapa);

  final TipoRefugio tipo;
  final String nombre;

  /// Lo que dice el Gavilán Gris al terminar.
  final String disculpa;

  /// `.` camino, `#` obstáculo, `~` agua, `=` puente, `*` arbusto, `S` inicio, `P` puerta,
  /// `a` y `b` extremos de la ronda del animal.
  final List<String> mapa;

  bool get esCueva => tipo == TipoRefugio.cueva;
}

class Zona {
  const Zona({
    required this.nombre,
    required this.provincia,
    required this.region,
    required this.animal,
    required this.lon,
    required this.lat,
    required this.historia,
    required this.refugios,
  });

  final String nombre;
  final String provincia;
  final Region region;
  final Animal animal;
  final double lon;
  final double lat;
  final String historia;
  final List<Refugio> refugios;
}
