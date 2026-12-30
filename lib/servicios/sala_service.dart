import 'dart:async';
import 'dart:math';

import '../modelos/podio.dart';
import '../modelos/sala.dart';

/// Error con un mensaje listo para mostrar y leer en voz alta.
class SalaException implements Exception {
  const SalaException(this.mensaje);
  final String mensaje;
}

// Sin 0/O ni 1/I/L, que se confunden al leerlos o dictarlos.
const _letras = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

String codigoAlAzar(Random azar) =>
    List.generate(4, (_) => _letras[azar.nextInt(_letras.length)]).join();

bool esCodigo(String texto) =>
    texto.length == 4 && texto.split('').every(_letras.contains);

/// Contrato de las salas. Hay dos: por turnos en un teléfono (esta) y por
/// internet (sala_firestore_service.dart).
abstract interface class SalaService {
  /// `true` si las salas conectan dispositivos distintos.
  bool get enLinea;

  /// Id con el que este dispositivo entra a las salas.
  Future<String> identificarse();

  Future<Sala> crear(Jugador anfitrion);
  Future<Sala> unirse(String codigo, Jugador jugador);

  /// Reemplaza los datos del jugador con el mismo id (p. ej. otro héroe).
  Future<void> actualizar(String codigo, Jugador jugador);
  Future<void> salir(String codigo, String idJugador);

  /// Sube el resultado de una carrera (ver [Sala.resultados]).
  Future<void> publicar(
    String codigo,
    String idJugador,
    String clave,
    Resultado resultado,
  );

  /// Da la salida de una partida a toda la sala.
  Future<void> iniciar(String codigo, int nivel);

  /// Avisa cada vez que cambian los jugadores, los resultados o la salida.
  Stream<Sala> observar(String codigo);
}

/// Salas en memoria: aplica las reglas reales, pero solo en este dispositivo.
class SalaLocalService implements SalaService {
  SalaLocalService({Random? azar, this.enLinea = false})
    : _azar = azar ?? Random();

  final Random _azar;
  final _salas = <String, Sala>{};
  final _cambios = StreamController<Sala>.broadcast();

  /// En las pruebas, `true` hace de servidor para varios jugadores.
  @override
  final bool enLinea;

  @override
  Future<String> identificarse() async => 'jugador${_azar.nextInt(1 << 31)}';

  @override
  Future<Sala> crear(Jugador anfitrion) async {
    String codigo;
    do {
      codigo = codigoAlAzar(_azar);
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
  Future<void> publicar(
    String codigo,
    String idJugador,
    String clave,
    Resultado resultado,
  ) async {
    final sala = _salas[codigo]?.conResultado(clave, idJugador, resultado);
    if (sala == null) return;
    _salas[codigo] = sala;
    _cambios.add(sala);
  }

  @override
  Future<void> iniciar(String codigo, int nivel) async {
    final sala = _salas[codigo];
    if (sala == null) return;
    _guardar(
      codigo,
      sala.jugadores,
      inicio: Inicio(
        nivel: nivel,
        vuelta: sala.vueltaNueva(nivel),
        en: max(
          (sala.inicio?.en ?? 0) + 1,
          DateTime.now().millisecondsSinceEpoch,
        ),
      ),
    );
  }

  @override
  Stream<Sala> observar(String codigo) =>
      _cambios.stream.where((s) => s.codigo == codigo);

  Sala _guardar(String codigo, List<Jugador> jugadores, {Inicio? inicio}) {
    final sala = Sala(
      codigo: codigo,
      jugadores: List.unmodifiable(jugadores),
      enLinea: enLinea,
      resultados: _salas[codigo]?.resultados ?? const {},
      inicio: inicio ?? _salas[codigo]?.inicio,
    );
    _salas[codigo] = sala;
    _cambios.add(sala);
    return sala;
  }
}
