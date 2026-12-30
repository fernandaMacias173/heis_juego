import '../juego/catalogo.dart';
import 'heroe.dart';
import 'podio.dart';
import 'tienda.dart';

/// Lo único que los demás ven de un jugador. A propósito no incluye ni el
/// correo ni el modo de accesibilidad.
class Jugador {
  const Jugador({
    required this.id,
    required this.nombre,
    required this.heroe,
    this.ropa,
  });

  final String id;
  final String nombre;
  final Heroe heroe;

  /// Lo que lleva puesto; `null` si juega en este mismo dispositivo.
  final Set<Prenda>? ropa;
}

/// Salida que dio el creador de la sala para que todos empiecen a la vez.
class Inicio {
  const Inicio({required this.nivel, required this.vuelta, required this.en});

  final int nivel;
  final int vuelta;

  /// Milisegundos según el servidor. Distingue una salida de otra.
  final int en;

  String get clave => Sala.claveDe(nivel, vuelta);
}

class Sala {
  const Sala({
    required this.codigo,
    required this.jugadores,
    this.enLinea = false,
    this.resultados = const {},
    this.inicio,
  });

  static const maxJugadores = 4;

  final String codigo;
  final List<Jugador> jugadores;

  /// `true` si cada quien juega en su propio teléfono.
  final bool enLinea;

  /// Resultados en línea: por clave de carrera y luego por id de jugador.
  ///
  /// Una carrera es un refugio y su número de vuelta. La primera vez de cada
  /// uno se compara con la primera de los demás, la segunda con la segunda...
  /// Así hay revancha sin que nadie tenga que esperar para empezar.
  final Map<String, Map<String, Resultado>> resultados;

  /// Última salida en grupo.
  final Inicio? inicio;

  /// Quien creó la sala; si se va, el siguiente que entró.
  Jugador get anfitrion => jugadores.first;

  /// Vuelta para una salida en grupo: una que nadie haya usado.
  int vueltaNueva(int nivel) {
    final usadas = [
      if (inicio case final i? when i.nivel == nivel) i.vuelta,
      for (final clave in resultados.keys)
        if (leerClave(clave) case (final n, final v) when n == nivel) v,
    ];
    return usadas.fold(0, (a, v) => v >= a ? v + 1 : a);
  }

  bool get llena => jugadores.length >= maxJugadores;

  static String claveDe(int nivel, int vuelta) => 'n${nivel}v$vuelta';

  /// Nivel y vuelta, o `null` si la clave no es válida.
  static (int nivel, int vuelta)? leerClave(String clave) {
    final m = RegExp(r'^n(\d{1,2})v(\d{1,2})$').firstMatch(clave);
    if (m == null) return null;
    final nivel = int.parse(m[1]!);
    return nivel < totalNiveles ? (nivel, int.parse(m[2]!)) : null;
  }

  /// La próxima carrera de [id] en ese refugio.
  String siguienteClave(int nivel, String id) {
    var vuelta = 0;
    while (resultados[claveDe(nivel, vuelta)]?.containsKey(id) ?? false) {
      vuelta++;
    }
    return claveDe(nivel, vuelta);
  }

  /// Quienes están en la sala y aún no terminan esa carrera.
  List<Jugador> faltan(String clave) => [
    for (final j in jugadores)
      if (!(resultados[clave]?.containsKey(j.id) ?? false)) j,
  ];

  /// Ya se pueden repartir los premios: compitieron al menos dos y no falta
  /// nadie de los que siguen en la sala.
  bool completa(String clave) =>
      (resultados[clave]?.length ?? 0) > 1 && faltan(clave).isEmpty;

  List<Puesto> puestos(String clave) =>
      clasificar([...?resultados[clave]?.values]);

  Sala conResultado(String clave, String id, Resultado r) => Sala(
    codigo: codigo,
    jugadores: jugadores,
    enLinea: enLinea,
    inicio: inicio,
    resultados: {
      ...resultados,
      clave: {...?resultados[clave], id: r},
    },
  );
}
