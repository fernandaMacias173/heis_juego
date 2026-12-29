import 'dart:async';
import 'dart:math';

import '../modelos/sala.dart';

/// Error con un mensaje listo para mostrar y leer en voz alta.
class SalaException implements Exception {
  const SalaException(this.mensaje);
  final String mensaje;
}

/// Contrato del multijugador. Para jugar entre dispositivos basta con otra
/// implementación (Firebase, WebSocket...) y cambiarla en main.dart.
abstract interface class SalaService {
  /// `true` si las salas conectan dispositivos distintos.
  bool get enLinea;

  Future<Sala> crear(Jugador anfitrion);
  Future<Sala> unirse(String codigo, Jugador jugador);

  /// Reemplaza los datos del jugador con el mismo id (p. ej. otro héroe).
  Future<void> actualizar(String codigo, Jugador jugador);
  Future<void> salir(String codigo, String idJugador);

  /// Avisa cada vez que cambia la lista de jugadores.
  Stream<Sala> observar(String codigo);
}

/// Salas en memoria: aplica las reglas reales, pero solo en este dispositivo.
class SalaLocalService implements SalaService {
  SalaLocalService({Random? azar}) : _azar = azar ?? Random();

  // Sin 0/O ni 1/I/L, que se confunden al leerlos o dictarlos.
  static const _letras = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  final Random _azar;
  final _salas = <String, Sala>{};
  final _cambios = StreamController<Sala>.broadcast();

  @override
  bool get enLinea => false;

  @override
  Future<Sala> crear(Jugador anfitrion) async {
    String codigo;
    do {
      codigo = List.generate(
        4,
        (_) => _letras[_azar.nextInt(_letras.length)],
      ).join();
    } while (_salas.containsKey(codigo));
    return _guardar(codigo, [anfitrion]);
  }

  @override
  Future<Sala> unirse(String codigo, Jugador jugador) async {
    final clave = codigo.trim().toUpperCase();
    final sala = _salas[clave];
    if (sala == null) {
      throw const SalaException('No encontramos esa sala. Revisa el código.');
    }
    final otros = sala.jugadores.where((j) => j.id != jugador.id).toList();
    if (otros.length >= Sala.maxJugadores) {
      throw const SalaException('La sala ya tiene 4 jugadores.');
    }
    return _guardar(clave, [...otros, jugador]);
  }

  @override
  Future<void> actualizar(String codigo, Jugador jugador) async {
    final sala = _salas[codigo];
    if (sala == null) return;
    _guardar(codigo, [
      for (final j in sala.jugadores) j.id == jugador.id ? jugador : j,
    ]);
  }

  @override
  Future<void> salir(String codigo, String idJugador) async {
    final sala = _salas[codigo];
    if (sala == null) return;
    final quedan = sala.jugadores.where((j) => j.id != idJugador).toList();
    if (quedan.isEmpty) {
      _salas.remove(codigo);
    } else {
      _guardar(codigo, quedan);
    }
  }

  @override
  Stream<Sala> observar(String codigo) =>
      _cambios.stream.where((s) => s.codigo == codigo);

  Sala _guardar(String codigo, List<Jugador> jugadores) {
    final sala = Sala(codigo: codigo, jugadores: List.unmodifiable(jugadores));
    _salas[codigo] = sala;
    _cambios.add(sala);
    return sala;
  }
}
