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
  serpiente('la serpiente', 'cuida su orilla del río'),
  murcielago('el murciélago', 'cuida sus platanales'),
  cangrejo('el cangrejo', 'cuida su pedacito de playa'),
  zorro('el zorro andino', 'cuida su madriguera'),
  condor('el cóndor', 'cuida su nido'),
  conejo('el conejo de páramo', 'cuida sus pajonales'),
  mono('el mono machín', 'cuida sus frutas'),
  tucan('el tucán', 'cuida su árbol'),
  jaguar('el jaguar', 'cuida su territorio');

  const Animal(this.nombre, this.motivo);

  /// Con artículo, para usarlo dentro de una frase.
  final String nombre;
  final String motivo;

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

  /// `.` camino, `#` obstáculo, `~` agua, `=` puente, `S` inicio, `P` puerta,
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
