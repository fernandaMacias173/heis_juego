import 'dart:math';

import '../modelos/heroe.dart';

/// Reglas del minijuego frío/caliente. No depende de la interfaz, así que se
/// puede probar sola y más adelante sincronizar entre jugadores.

typedef Casilla = Point<int>;

enum Direccion {
  arriba(0, -1, 'arriba'),
  abajo(0, 1, 'abajo'),
  izquierda(-1, 0, 'a la izquierda'),
  derecha(1, 0, 'a la derecha');

  const Direccion(this.dx, this.dy, this.texto);

  final int dx;
  final int dy;
  final String texto;

  Casilla desde(Casilla c, [int pasos = 1]) =>
      Casilla(c.x + dx * pasos, c.y + dy * pasos);
}

enum Terreno {
  camino('.'),
  piedra('#'),
  agua('~'),
  puente('=');

  const Terreno(this.simbolo);
  final String simbolo;

  bool get transitable => this == camino || this == puente;
}

/// Cinco niveles de cercanía; `intensidad` también define la vibración.
enum Calor {
  congelado('Congelado'),
  frio('Frío'),
  tibio('Tibio'),
  caliente('Caliente'),
  ardiendo('¡Ardiendo!');

  const Calor(this.texto);
  final String texto;

  int get intensidad => index + 1;

  static Calor segunPasos(int pasos) => switch (pasos) {
    <= 1 => ardiendo,
    <= 3 => caliente,
    <= 5 => tibio,
    <= 8 => frio,
    _ => congelado,
  };
}

class Nivel {
  const Nivel({
    required this.nombre,
    required this.descripcion,
    required this.inicio,
    required this.mapa,
    required this.hallazgo,
    required this.sprite,
    required this.disculpa,
    this.esCueva = false,
  });

  final String nombre;
  final String descripcion;
  final Casilla inicio;

  /// Una letra por casilla; ver [Terreno.simbolo].
  final List<String> mapa;
  final String hallazgo;
  final String sprite;

  /// Lo que dice el Gavilán Gris al ser descubierto.
  final String disculpa;
  final bool esCueva;
}

const nivelesManabi = [
  Nivel(
    nombre: 'El riachuelo',
    descripcion: 'Un pollito está escondido junto al riachuelo.',
    inicio: Casilla(0, 6),
    mapa: [
      '..~....',
      '.#~..#.',
      '..=....',
      '..~.#..',
      '.#~....',
      '..~..#.',
      '..=....',
    ],
    hallazgo: 'un pollito',
    sprite: Sprites.pollito,
    disculpa: '¿Ahí lo dejé? ¡Es que sus plumitas brillaban tanto!',
  ),
  Nivel(
    nombre: 'La cascada',
    descripcion: 'Un huevo brillante quedó cerca de la cascada.',
    inicio: Casilla(0, 6),
    mapa: [
      '.~~~~#.',
      '..~~...',
      '#.=..#.',
      '..~....',
      '..~#...',
      '.#=...#',
      '..~....',
    ],
    hallazgo: 'un huevo',
    sprite: Sprites.huevo,
    disculpa: '¡Mi huevo de colores! Bueno... el de Mamá Valiente.',
  ),
  Nivel(
    nombre: 'La cueva secreta',
    descripcion:
        'Detrás de la cascada hay una cueva oscura. Un pollito pía '
        'adentro.',
    inicio: Casilla(3, 6),
    mapa: [
      '.#...#.',
      '...#...',
      '.#...#.',
      '...#...',
      '##...#.',
      '...#...',
      '.#...#.',
    ],
    hallazgo: 'un pollito',
    sprite: Sprites.pollito,
    disculpa: '¡Conque aquí estaba mi refugio! Gracias por recordármelo.',
    esCueva: true,
  ),
];

/// Partida de un nivel.
class Busqueda {
  Busqueda({required this.nivel, required this.heroe, Random? azar})
    : posicion = nivel.inicio,
      _terreno = [
        for (final fila in nivel.mapa)
          [
            for (final s in fila.split(''))
              Terreno.values.firstWhere((t) => t.simbolo == s),
          ],
      ] {
    // Se esconde lejos del inicio y siempre en un lugar al que se llega a pie.
    final desdeInicio = _medirPasos(nivel.inicio);
    final lejos = desdeInicio.values.reduce(max);
    final candidatas = [
      for (final e in desdeInicio.entries)
        if (e.value >= min(6, lejos)) e.key,
    ];
    escondite = candidatas[(azar ?? Random()).nextInt(candidatas.length)];
    _pasos = _medirPasos(escondite);
    visitadas[posicion] = calor;
  }

  static const usosPorNivel = 3;

  final Nivel nivel;
  final Heroe heroe;
  final List<List<Terreno>> _terreno;
  late final Casilla escondite;

  /// Pasos reales (rodeando obstáculos) desde cada casilla al escondite.
  late Map<Casilla, int> _pasos;

  Casilla posicion;
  Direccion mirando = Direccion.arriba;
  int usos = usosPorNivel;

  /// Rastro de pistas que deja el héroe.
  final visitadas = <Casilla, Calor>{};

  int get columnas => _terreno.first.length;
  int get filas => _terreno.length;
  int get pasosRestantes => _pasos[posicion]!;
  bool get encontrado => posicion == escondite;
  Calor get calor => Calor.segunPasos(pasosRestantes);

  bool dentro(Casilla c) =>
      c.x >= 0 && c.y >= 0 && c.x < columnas && c.y < filas;
  Terreno terrenoEn(Casilla c) => _terreno[c.y][c.x];
  bool _libre(Casilla c) => dentro(c) && terrenoEn(c).transitable;

  /// Avanza una casilla y devuelve el mensaje para voz y subtítulo.
  String mover(Direccion dir) {
    mirando = dir;
    final destino = dir.desde(posicion);
    if (!dentro(destino)) return 'Hasta aquí llega el camino.';
    if (!_libre(destino)) {
      return terrenoEn(destino) == Terreno.agua
          ? 'Hay agua ${dir.texto}.'
          : 'Hay una piedra ${dir.texto}.';
    }
    final antes = pasosRestantes;
    _pisar(destino);
    if (encontrado) return '¡Encontraste ${nivel.hallazgo}!';
    return '${calor.texto}. '
        '${pasosRestantes < antes ? 'Te acercas.' : 'Te alejas.'}';
  }

  /// Usa el poder del héroe. Solo gasta un uso si tuvo efecto.
  String usarHabilidad() {
    if (usos == 0) return 'Ya no quedan usos de ${heroe.habilidad}.';
    final (funciono, mensaje) = switch (heroe) {
      Heroe.doki => (true, '¡Okey Doki! Huele a plumitas ${_rumbo().texto}.'),
      Heroe.gallina => (
        true,
        pasosRestantes == 1
            ? '¡Pío, pío! Está a un paso.'
            : '¡Pío, pío! Está a $pasosRestantes pasos.',
      ),
      Heroe.violeta => _planear(),
      Heroe.gatito => _zarpazo(),
    };
    if (funciono) usos--;
    return encontrado ? '¡Encontraste ${nivel.hallazgo}!' : mensaje;
  }

  /// Describe el lugar: posición, pista y salidas libres.
  String describir() {
    final salidas = [
      for (final d in Direccion.values)
        if (_libre(d.desde(posicion))) d.texto,
    ];
    return '$textoPosicion ${calor.texto}. '
        'Puedes ir ${salidas.join(', ')}.';
  }

  String get textoPosicion =>
      'Fila ${posicion.y + 1}, columna ${posicion.x + 1}.';

  /// Primer paso del camino más corto.
  Direccion _rumbo() => Direccion.values.firstWhere(
    (d) => _pasos[d.desde(posicion)] == pasosRestantes - 1,
  );

  (bool, String) _planear() {
    final destino = mirando.desde(posicion, 2);
    // Exigir pasos conocidos evita aterrizar en un rincón sin salida.
    if (!_libre(destino) || !_pasos.containsKey(destino)) {
      return (false, 'No hay dónde aterrizar ${mirando.texto}.');
    }
    _pisar(destino);
    return (true, '¡A volar! ${calor.texto}.');
  }

  (bool, String) _zarpazo() {
    var rompio = false;
    var avance = 0;
    while (avance < 3 && !encontrado) {
      final destino = mirando.desde(posicion);
      if (!dentro(destino)) break;
      if (terrenoEn(destino) == Terreno.piedra && !rompio) {
        rompio = true;
        _terreno[destino.y][destino.x] = Terreno.camino;
        _pasos = _medirPasos(escondite); // Se abrió un camino nuevo.
      }
      if (!_libre(destino)) break;
      _pisar(destino);
      avance++;
    }
    if (avance == 0) return (false, 'No hay espacio ${mirando.texto}.');
    return (
      true,
      '¡Zarpazo!${rompio ? ' Rompiste una piedra.' : ''} ${calor.texto}.',
    );
  }

  void _pisar(Casilla c) {
    posicion = c;
    visitadas[c] = calor;
  }

  /// Recorrido en anchura: pasos mínimos desde [origen] a cada casilla.
  Map<Casilla, int> _medirPasos(Casilla origen) {
    final pasos = {origen: 0};
    final cola = [origen];
    for (var i = 0; i < cola.length; i++) {
      for (final d in Direccion.values) {
        final vecina = d.desde(cola[i]);
        if (_libre(vecina) && !pasos.containsKey(vecina)) {
          pasos[vecina] = pasos[cola[i]]! + 1;
          cola.add(vecina);
        }
      }
    }
    return pasos;
  }
}
