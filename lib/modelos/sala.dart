import 'heroe.dart';

/// Lo único que los demás ven de un jugador. A propósito no incluye ni el
/// correo ni el modo de accesibilidad.
class Jugador {
  const Jugador({required this.id, required this.nombre, required this.heroe});

  final String id;
  final String nombre;
  final Heroe heroe;
}

class Sala {
  const Sala({required this.codigo, required this.jugadores});

  static const maxJugadores = 4;

  final String codigo;
  final List<Jugador> jugadores;

  bool get llena => jugadores.length >= maxJugadores;
}
