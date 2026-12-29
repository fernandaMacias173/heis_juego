import 'dart:math';

import '../modelos/heroe.dart';
import '../modelos/modo_acceso.dart';
import '../modelos/mundo.dart';
import '../modelos/tienda.dart';

/// Motor único del juego: recibe datos (zona + refugio) y reglas, y no sabe
/// nada de la interfaz. El tiempo entra por [Partida.avanzar], así que se
/// puede probar sin relojes reales.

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
  camino,
  obstaculo,
  agua,
  puente,

  /// Se puede pisar y sirve de escondite.
  arbusto;

  bool get transitable => this != obstaculo && this != agua;
  bool get tapaLaVista => this == obstaculo || this == arbusto;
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

  /// El texto como frase completa, sin duplicar la puntuación.
  String get frase => texto.endsWith('!') ? texto : '$texto.';

  int get intensidad => index + 1;

  static Calor segunPasos(int pasos) => switch (pasos) {
    <= 1 => ardiendo,
    <= 3 => caliente,
    <= 5 => tibio,
    <= 8 => frio,
    _ => congelado,
  };
}

/// Ritmo y resistencia según el modo. Tiempos en milisegundos.
class Reglas {
  const Reglas({
    required this.pasoAnimal,
    required this.energia,
    required this.mareo,
    required this.pared,
    required this.pasoPared,
  });

  factory Reglas.para(ModoAcceso modo, {required bool pared}) {
    final (animal, energia, mareo, muro) = switch (modo) {
      ModoAcceso.estandar => (900, 3, 6000, 10000),
      ModoAcceso.auditivo => (1100, 3, 7000, 12000),
      ModoAcceso.suave => (1800, 5, 10000, 20000),
      ModoAcceso.visual => (2400, 5, 14000, 30000),
    };
    return Reglas(
      pasoAnimal: animal,
      energia: energia,
      mareo: mareo,
      pared: pared,
      pasoPared: muro,
    );
  }

  final int pasoAnimal;
  final int energia;
  final int mareo;
  final bool pared;
  final int pasoPared;
}

enum Evento {
  paso,
  bloqueo,
  informe,
  tesoro,
  objeto,
  moneda,
  poder,
  onda,
  escudo,
  mareo,

  /// Mareo con la debilidad del animal.
  superEfectivo,

  /// El objeto no le hace nada.
  inmune,
  alerta,

  /// Dejó de verte y te busca.
  rastroPerdido,
  golpe,
  avisoPared,
  avancePared,
  gano,
  perdio,
}

/// Algo que ocurrió: el texto va a voz y subtítulos; la casilla, al efecto.
class Suceso {
  const Suceso(this.evento, this.texto, [this.donde]);

  final Evento evento;
  final String texto;
  final Casilla? donde;
}

/// Estado del animal local.
class Patrulla {
  Patrulla(this.ruta) : posicion = ruta.first;

  final List<Casilla> ruta;
  Casilla posicion;
  int _indice = 0;
  int _sentido = 1;
  int _persecucion = 0;
  int _descanso = 0;
  int _busqueda = 0;

  /// Último lugar donde vio al héroe.
  Casilla? _rastro;
  int _mareado = 0;
  int _acumulado = 0;

  bool get mareado => _mareado > 0;
  bool get persiguiendo => _persecucion > 0;
  bool get buscando => _busqueda > 0;
}

class Partida {
  Partida({
    required this.zona,
    required this.refugio,
    required this.heroe,
    required this.reglas,
    this.ventaja,
    Map<Objeto, int> inventario = const {},
    this.especiales = 0,
    Random? azar,
  }) : inventario = {...inventario},
       energiaMaxima = reglas.energia + (ventaja == Ventaja.energia ? 1 : 0),
       usos = 3 + (ventaja == Ventaja.habilidad ? 2 : 0),
       _tiempoPared =
           (reglas.pasoPared * 1.5).round() +
           (ventaja == Ventaja.tiempo ? reglas.pasoPared : 0) {
    late Casilla a, b;
    _terreno = [
      for (final (y, fila) in refugio.mapa.indexed)
        [
          for (final (x, letra) in fila.split('').indexed)
            switch (letra) {
              '#' => Terreno.obstaculo,
              '~' => Terreno.agua,
              '=' => Terreno.puente,
              '*' => Terreno.arbusto,
              'S' => _marcar(() => inicio = Casilla(x, y)),
              'P' => _marcar(() => puerta = Casilla(x, y)),
              'a' => _marcar(() => a = Casilla(x, y)),
              'b' => _marcar(() => b = Casilla(x, y)),
              _ => Terreno.camino,
            },
        ],
    ];
    posicion = inicio;
    filaPared = filas;
    energia = energiaMaxima;
    animal = Patrulla(_camino(a, b));
    _esconder(azar ?? Random());
    _recalcular();
    _verAlrededor();
    visitadas[posicion] = calor;
  }

  static const totalTesoros = 3;
  static const manaMaximo = 6;
  static const costoAtaque = 2;
  static const _alcanceAtaque = 2;
  static const _avisoPared = 3000;

  final Zona zona;
  final Refugio refugio;
  final Heroe heroe;
  final Reglas reglas;
  final Ventaja? ventaja;
  final Map<Objeto, int> inventario;
  final int energiaMaxima;

  late final List<List<Terreno>> _terreno;
  late final Casilla inicio;
  late final Casilla puerta;
  late Casilla posicion;

  /// `null` cuando el peligro lo hizo irse a un lugar seguro.
  Patrulla? animal;

  final tesoros = <Casilla>{};
  final objetos = <Casilla, Objeto>{};

  /// Moneditas, casi siempre dentro de arbustos o en rincones.
  final monedas = <Casilla>{};
  int monedasHalladas = 0;

  /// Dónde está el objeto especial del héroe, si en este refugio hay uno.
  Casilla? dondeEspecial;

  /// Cuántos objetos especiales lleva.
  int especiales;

  /// Escondites marcados por el huesito de Doki.
  final marcadas = <Casilla>{};

  /// Rastro de pistas; se borra al encontrar un tesoro porque ya no sirve.
  final visitadas = <Casilla, Calor>{};

  /// Casillas ya vistas en una cueva.
  final vistas = <Casilla>{};

  /// Primera fila cubierta por el peligro, que sube desde abajo.
  late int filaPared;

  Direccion mirando = Direccion.arriba;
  late int energia;
  int mana = 0;
  int usos;
  int estrellas = 0;

  /// Tiempo de juego, sin contar las pausas.
  int tiempo = 0;
  int objetosRecogidos = 0;
  bool escudo = false;
  bool ganada = false;
  bool perdida = false;

  /// Cambia cuando hay que redibujar el terreno.
  int version = 0;

  int _tiempoPared;
  bool _paredAvisada = false;
  int _invulnerable = 0;
  late Map<Casilla, int> _pasos;
  late Map<Casilla, int> _pasosPuerta;

  Especial get especial => Especial.de(heroe);

  int get columnas => _terreno.first.length;
  int get filas => _terreno.length;
  bool get escondido => terrenoEn(posicion) == Terreno.arbusto;

  /// 1000 por estrella, 200 por objeto y hasta 1200 por rapidez (se pierden 10
  /// por segundo). Un huevo más siempre vale casi tanto como ir volando.
  int get puntos =>
      estrellas * 1000 +
      objetosRecogidos * 200 +
      max(0, 1200 - tiempo ~/ 1000 * 10);

  bool get terminada => ganada || perdida;
  bool get protegido => _invulnerable > 0;
  bool get peligroInminente => reglas.pared && _tiempoPared <= _avisoPared;
  int get pasosRestantes => _pasos[posicion] ?? 99;
  Calor get calor => Calor.segunPasos(pasosRestantes);

  String get nombreObstaculo =>
      refugio.esCueva ? 'una piedra' : zona.region.obstaculo;

  Terreno terrenoEn(Casilla c) => _terreno[c.y][c.x];
  bool cubierta(Casilla c) => c.y >= filaPared;
  bool _dentro(Casilla c) =>
      c.x >= 0 && c.y >= 0 && c.x < columnas && c.y < filas;
  bool libre(Casilla c) =>
      _dentro(c) && !cubierta(c) && terrenoEn(c).transitable;

  // --- Acciones del jugador ------------------------------------------------

  List<Suceso> mover(Direccion dir) {
    if (terminada) return const [];
    mirando = dir;
    final destino = dir.desde(posicion);
    if (!libre(destino)) return [Suceso(Evento.bloqueo, _motivo(destino))];
    if (_chocaCon(destino)) return _golpe(empujar: false);

    final antes = pasosRestantes;
    final sucesos = _pisar(destino);
    if (sucesos.isNotEmpty) return sucesos;
    return [
      Suceso(
        Evento.paso,
        '${calor.frase} '
        '${pasosRestantes < antes ? 'Te acercas.' : 'Te alejas.'}'
        '${escondido ? ' Aquí estás escondido.' : ''}',
        destino,
      ),
    ];
  }

  /// Poder propio del héroe. Solo gasta un uso si tuvo efecto.
  List<Suceso> usarHabilidad() {
    if (terminada) return const [];
    if (usos == 0) return _informe('Ya no quedan usos de ${heroe.habilidad}.');
    final sucesos = switch (heroe) {
      Heroe.doki => [Suceso(Evento.poder, '¡Okey Doki! ${_rumbo()}', posicion)],
      Heroe.gallina => [
        Suceso(
          Evento.poder,
          tesoros.isEmpty
              ? 'Ya no quedan pollitos aquí. La puerta está a '
                    '$pasosRestantes pasos.'
              : '¡Pío, pío! El más cercano está a $pasosRestantes '
                    '${pasosRestantes == 1 ? 'paso' : 'pasos'}.',
          posicion,
        ),
      ],
      Heroe.violeta => _planear(),
      Heroe.gatito => _correr('¡Zarpazo!', rompe: true),
    };
    if (sucesos.any((s) => s.evento != Evento.informe)) usos--;
    return sucesos;
  }

  /// Ataque con maná: marea al animal un rato, sin hacerle daño.
  List<Suceso> atacar() {
    if (terminada) return const [];
    final a = animal;
    if (a == null) return _informe('Ya no hay ningún animal cerca.');
    if (a.mareado) {
      return _informe('${zona.animal.nombreInicial} ya está mareado.');
    }
    if (mana < costoAtaque) {
      return _informe('Te falta maná. Encuentra un huevo o pollito.');
    }
    if (_distancia(a.posicion, posicion) > _alcanceAtaque) {
      return _informe('Muy lejos. ${_dondeAnimal()}');
    }
    mana -= costoAtaque;
    return [_marear()];
  }

  /// Usa un objeto guardado. Si no sirve de nada, no se gasta.
  List<Suceso> usarObjeto(Objeto objeto) {
    if (terminada) return const [];
    final cantidad = inventario[objeto] ?? 0;
    if (cantidad == 0) {
      return _informe('No tienes ${objeto.nombre.toLowerCase()}.');
    }
    final sucesos = switch (objeto) {
      Objeto.pescado => _ondaDeChoque(),
      Objeto.aji => _correr('¡Impulso!', marea: true),
      Objeto.mora => _ponerEscudo(),
    };
    // Descubrir que algo no le afecta no cuesta el objeto.
    if (sucesos.any(
      (s) => s.evento != Evento.informe && s.evento != Evento.inmune,
    )) {
      inventario[objeto] = cantidad - 1;
    }
    return sucesos;
  }

  /// Usa el objeto especial del héroe. Si no sirve de nada, no se gasta.
  List<Suceso> usarEspecial() {
    if (terminada) return const [];
    if (especiales == 0) {
      return _informe(
        'No te queda: ${especial.nombre}. Hay en los refugios y en la tienda.',
      );
    }
    final sucesos = switch (especial) {
      Especial.huesito => _olfatear(),
      Especial.pluma => _sobrevolar(),
      Especial.cascaron => _empujon(),
      Especial.garrita => _romperAlrededor(),
    };
    if (sucesos.any((s) => s.evento != Evento.informe)) especiales--;
    return sucesos;
  }

  List<Suceso> _olfatear() {
    final distancias = _medir({posicion});
    final huevos = tesoros.toList()
      ..sort((a, b) => (distancias[a] ?? 99).compareTo(distancias[b] ?? 99));
    final nuevas = {
      ...huevos.take(1),
      ...objetos.keys,
      ...monedas,
      ?dondeEspecial,
    }.difference(marcadas);
    if (nuevas.isEmpty) {
      return _informe('No queda nada escondido por olfatear.');
    }
    marcadas.addAll(nuevas);
    return [
      Suceso(Evento.poder, '¡Snif, snif! ${_describirMarcas()}', posicion),
    ];
  }

  String _describirMarcas() {
    String lugar(Casilla c) => 'fila ${c.y + 1}, columna ${c.x + 1}';
    return [
      for (final c in marcadas)
        if (tesoros.contains(c))
          'Huevo o pollito en ${lugar(c)}.'
        else if (monedas.contains(c))
          'Moneda en ${lugar(c)}.'
        else if (objetos[c] case final o?)
          '${o.nombre} en ${lugar(c)}.'
        else if (c == dondeEspecial)
          '${especial.nombre} en ${lugar(c)}.',
    ].join(' ');
  }

  /// Aterriza en la primera casilla libre detrás de lo que estorba.
  List<Suceso> _sobrevolar() {
    if (libre(mirando.desde(posicion))) {
      return _informe('No hay nada que sobrevolar ${mirando.texto}.');
    }
    for (var i = 2; _dentro(mirando.desde(posicion, i)); i++) {
      final destino = mirando.desde(posicion, i);
      if (!libre(destino) || _chocaCon(destino)) continue;
      final origen = posicion;
      final hallazgos = _pisar(destino);
      return [
        Suceso(Evento.poder, '¡Vuelo alto! ${calor.frase}', origen),
        ...hallazgos,
      ];
    }
    return _informe('No hay dónde aterrizar ${mirando.texto}.');
  }

  List<Suceso> _empujon() {
    final a = animal;
    final cerca = a != null && _distancia(a.posicion, posicion) <= 3;
    if (!cerca && escudo) return _ponerEscudo();
    escudo = true;
    final sucesos = [Suceso(Evento.escudo, '¡Cascarón protector!', posicion)];
    if (cerca) {
      final dx = a.posicion.x - posicion.x;
      final dy = a.posicion.y - posicion.y;
      final lejos = dx.abs() > dy.abs()
          ? (dx > 0 ? Direccion.derecha : Direccion.izquierda)
          : (dy > 0 ? Direccion.abajo : Direccion.arriba);
      for (var i = 0; i < 3; i++) {
        final c = lejos.desde(a.posicion);
        if (!libre(c) || c == puerta) break;
        a.posicion = c;
      }
      sucesos.add(_marear());
    }
    return sucesos;
  }

  List<Suceso> _romperAlrededor() {
    var rotas = 0;
    for (var y = -1; y <= 1; y++) {
      for (var x = -1; x <= 1; x++) {
        final c = Casilla(posicion.x + x, posicion.y + y);
        if (_dentro(c) && !cubierta(c) && terrenoEn(c) == Terreno.obstaculo) {
          _terreno[c.y][c.x] = Terreno.camino;
          rotas++;
        }
      }
    }
    if (rotas == 0) return _informe('No tienes piedras alrededor.');
    _recalcular();
    return [
      Suceso(
        Evento.poder,
        '¡Rompepiedras! ${rotas == 1 ? 'Se abrió un paso' : 'Se abrieron '
                  '$rotas pasos'}.',
        posicion,
      ),
    ];
  }

  /// Describe el lugar: posición, pista, salidas, animal y puerta.
  String describir() {
    final salidas = [
      for (final d in Direccion.values)
        if (libre(d.desde(posicion)))
          terrenoEn(d.desde(posicion)) == Terreno.arbusto
              ? '${d.texto} a un arbusto'
              : d.texto,
    ];
    return '$textoPosicion ${escondido ? 'Estás en un arbusto. ' : ''}'
            '${calor.frase} '
            'Puedes ir ${salidas.join(', ')}. ${_dondeAnimal()} '
            'La puerta está en la fila ${puerta.y + 1}, columna ${puerta.x + 1}. ${_describirMarcas()}'
        .trimRight();
  }

  String get textoPosicion =>
      'Fila ${posicion.y + 1}, columna ${posicion.x + 1}.';

  // --- Paso del tiempo -----------------------------------------------------

  /// Avanza [ms] milisegundos: animal, mareos y peligro.
  List<Suceso> avanzar(int ms) {
    if (terminada) return const [];
    final sucesos = <Suceso>[];
    tiempo += ms;
    _invulnerable = max(0, _invulnerable - ms);

    final a = animal;
    if (a != null) {
      if (a.mareado) {
        a._mareado -= ms;
      } else {
        a._acumulado += ms;
        if (a._acumulado >= reglas.pasoAnimal) {
          a._acumulado = 0;
          sucesos.addAll(_moverAnimal(a));
        }
      }
    }

    if (reglas.pared && !terminada) {
      _tiempoPared -= ms;
      if (_tiempoPared <= 0) {
        sucesos.addAll(_subirPared());
      } else if (_tiempoPared <= _avisoPared && !_paredAvisada) {
        _paredAvisada = true;
        sucesos.add(Suceso(Evento.avisoPared, zona.region.aviso));
      }
    }
    return sucesos;
  }

  List<Suceso> _moverAnimal(Patrulla a) {
    if (a._descanso > 0) a._descanso--;
    final teVe = _teVe(a);
    if (!a.persiguiendo && a._descanso == 0 && teVe) {
      // Avisa y espera un turno: siempre hay tiempo de reaccionar.
      a
        .._persecucion = 8
        .._busqueda = 0
        .._rastro = posicion;
      return [
        Suceso(
          Evento.alerta,
          '¡${zona.animal.nombreInicial} te vio! ${_dondeAnimal()}',
          a.posicion,
        ),
      ];
    }
    if (a.persiguiendo) {
      if (!teVe) {
        a
          .._persecucion = 0
          .._busqueda = 4;
        return [
          Suceso(
            Evento.rastroPerdido,
            '${zona.animal.nombreInicial} perdió tu rastro.',
            a.posicion,
          ),
        ];
      }
      a
        .._rastro = posicion
        .._persecucion -= 1;
      if (!a.persiguiendo) a._descanso = 5; // Se cansó.
      _acercar(a, posicion);
    } else if (a.buscando) {
      // Curiosea donde te vio por última vez y luego vuelve a su ronda.
      a._busqueda--;
      _acercar(a, a._rastro!);
    } else if (a.posicion == a.ruta[a._indice]) {
      final siguiente = a._indice + a._sentido;
      if (siguiente < 0 ||
          siguiente >= a.ruta.length ||
          !libre(a.ruta[siguiente])) {
        a._sentido = -a._sentido;
      } else {
        a._indice = siguiente;
        a.posicion = a.ruta[siguiente];
      }
    } else {
      _acercar(a, a.ruta[a._indice]);
    }
    if (a.posicion == posicion && !protegido) {
      return _golpe(empujar: true);
    }
    return const [];
  }

  /// Un paso por el camino más corto, sin pisar la puerta. Si no persigue,
  /// rodea el arbusto del héroe: esconderse bien siempre funciona.
  void _acercar(Patrulla a, Casilla meta) {
    final pasos = _medir(
      {meta},
      evita: {puerta, if (escondido && !a.persiguiendo) posicion},
    );
    final actual = pasos[a.posicion];
    if (actual == null) return;
    for (final d in Direccion.values) {
      if (pasos[d.desde(a.posicion)] == actual - 1) {
        a.posicion = d.desde(a.posicion);
        return;
      }
    }
  }

  /// En su ronda solo descubre en línea recta, hasta 4 casillas. Si ya
  /// persigue, sigue con la mirada en cualquier dirección hasta 5.
  bool _teVe(Patrulla a) {
    if (protegido) return false;
    final distancia = _distancia(a.posicion, posicion);
    if (a.persiguiendo) {
      // Meterse en un arbusto con el animal al lado no engaña a nadie.
      if (escondido && distancia > 1) return false;
      return distancia <= 5 && _vistaLibre(a.posicion, posicion);
    }
    final enLinea = a.posicion.x == posicion.x || a.posicion.y == posicion.y;
    return !escondido &&
        enLinea &&
        distancia <= 4 &&
        _vistaLibre(a.posicion, posicion);
  }

  /// Recorre la recta entre dos casillas buscando rocas o arbustos en medio.
  bool _vistaLibre(Casilla a, Casilla b) {
    final pasos = max((a.x - b.x).abs(), (a.y - b.y).abs());
    for (var i = 1; i < pasos; i++) {
      final c = Casilla(
        (a.x + (b.x - a.x) * i / pasos).round(),
        (a.y + (b.y - a.y) * i / pasos).round(),
      );
      if (terrenoEn(c).tapaLaVista) return false;
    }
    return true;
  }

  List<Suceso> _subirPared() {
    filaPared--;
    version++;
    _tiempoPared = reglas.pasoPared;
    _paredAvisada = false;
    final region = zona.region;
    tesoros.removeWhere(cubierta);
    objetos.removeWhere((c, _) => cubierta(c));
    monedas.removeWhere(cubierta);
    marcadas.removeWhere(cubierta);
    if (dondeEspecial case final c? when cubierta(c)) dondeEspecial = null;

    final a = animal;
    if (a != null) {
      if (cubierta(a.posicion)) {
        animal = null;
      } else {
        // Conserva solo el tramo de ronda que sigue seco.
        final ronda = a.ruta.where((c) => !cubierta(c)).toList();
        if (ronda.length != a.ruta.length) {
          a.ruta
            ..clear()
            ..addAll(ronda.isEmpty ? [a.posicion] : ronda);
          a._indice = 0;
        }
      }
    }
    _recalcular();

    if (tesoros.isEmpty && estrellas == 0) {
      return _perder('${region.peligro} cubrió los huevos.');
    }
    if (!cubierta(posicion)) {
      return [Suceso(Evento.avancePared, '${region.peligro} avanzó.')];
    }
    if (filaPared == 0) return _perder('${region.peligro} cerró el paso.');
    return [
      ..._recibirDano('${region.peligro} te empujó.'),
      if (!perdida) ..._pisar(_refugioCercano()),
    ];
  }

  /// Casilla seca más próxima desde la que aún se llega a la puerta.
  Casilla _refugioCercano() => _pasosPuerta.keys
      .where((c) => c != puerta && c != animal?.posicion)
      .fold(
        puerta,
        (mejor, c) =>
            mejor == puerta ||
                _distancia(c, posicion) < _distancia(mejor, posicion)
            ? c
            : mejor,
      );

  // --- Golpes y poderes ----------------------------------------------------

  bool _chocaCon(Casilla c) {
    final a = animal;
    return a != null && a.posicion == c && !a.mareado && !protegido;
  }

  List<Suceso> _golpe({required bool empujar}) {
    final a = animal!;
    a
      .._persecucion = 0
      .._busqueda = 0
      .._descanso = 5;
    if (escudo) {
      escudo = false;
      _invulnerable = 600;
      return [
        Suceso(Evento.escudo, 'Tu escudo te protegió.'),
        _probar(Objeto.mora),
      ];
    }
    final sucesos = _recibirDano('${zona.animal.nombreInicial} te empujó.');
    if (empujar && !perdida) {
      final salidas = [
        for (final d in Direccion.values)
          if (libre(d.desde(posicion)) && d.desde(posicion) != puerta)
            d.desde(posicion),
      ];
      if (salidas.isNotEmpty) sucesos.addAll(_pisar(salidas.first));
    }
    return sucesos;
  }

  List<Suceso> _recibirDano(String causa) {
    energia--;
    _invulnerable = reglas.pasoAnimal * 2;
    if (energia <= 0) return _perder('$causa Te quedaste sin energía.');
    return [
      Suceso(
        Evento.golpe,
        '$causa Te ${energia == 1 ? 'queda 1 corazón' : 'quedan $energia '
                  'corazones'}.',
        posicion,
      ),
    ];
  }

  List<Suceso> _perder(String causa) {
    perdida = true;
    return [Suceso(Evento.perdio, causa, posicion)];
  }

  /// Efecto de un objeto sobre el animal, según su debilidad.
  Suceso _probar(Objeto objeto) {
    final especie = zona.animal;
    if (objeto == especie.inmune) {
      return Suceso(
        Evento.inmune,
        '¡No le afecta! ${especie.porQueInmune}',
        animal!.posicion,
      );
    }
    return _marear(fuerte: objeto == especie.debilidad);
  }

  Suceso _marear({bool fuerte = false}) {
    final a = animal!;
    a
      .._mareado = reglas.mareo * (fuerte ? 2 : 1)
      .._persecucion = 0
      .._busqueda = 0
      .._acumulado = 0;
    return Suceso(
      fuerte ? Evento.superEfectivo : Evento.mareo,
      '${fuerte ? '¡Súper efectivo! ' : ''}'
      '${zona.animal.nombreInicial} quedó viendo estrellitas.',
      a.posicion,
    );
  }

  List<Suceso> _ondaDeChoque() {
    final a = animal;
    if (a == null || a.mareado || _distancia(a.posicion, posicion) > 3) {
      return _informe('La onda no alcanzaría a nadie. ${_dondeAnimal()}');
    }
    final efecto = _probar(Objeto.pescado);
    return [
      if (efecto.evento != Evento.inmune)
        Suceso(Evento.onda, '¡Onda de choque!', posicion),
      efecto,
    ];
  }

  List<Suceso> _ponerEscudo() {
    if (escudo) return _informe('Ya tienes un escudo.');
    escudo = true;
    return [Suceso(Evento.escudo, '¡Escudo activado!', posicion)];
  }

  List<Suceso> _planear() {
    final destino = mirando.desde(posicion, 2);
    if (!libre(destino) || _chocaCon(destino)) {
      return _informe('No hay dónde aterrizar ${mirando.texto}.');
    }
    final origen = posicion;
    final hallazgos = _pisar(destino);
    return [
      Suceso(Evento.poder, '¡A volar! ${calor.frase}', origen),
      ...hallazgos,
    ];
  }

  /// Avanza hasta tres casillas de frente. [rompe] abre un obstáculo; [marea]
  /// atraviesa al animal y lo deja mareado.
  List<Suceso> _correr(String grito, {bool rompe = false, bool marea = false}) {
    final origen = posicion;
    final sucesos = <Suceso>[];
    var puedeRomper = rompe;
    for (var i = 0; i < 3 && !terminada; i++) {
      final destino = mirando.desde(posicion);
      if (!_dentro(destino) || cubierta(destino)) break;
      if (terrenoEn(destino) == Terreno.obstaculo && puedeRomper) {
        puedeRomper = false;
        _terreno[destino.y][destino.x] = Terreno.camino;
        _recalcular();
      }
      if (!libre(destino)) break;
      if (_chocaCon(destino)) {
        if (!marea) break;
        final efecto = _probar(Objeto.aji);
        sucesos.add(efecto);
        if (efecto.evento == Evento.inmune) break; // No lo deja pasar.
      }
      sucesos.addAll(_pisar(destino));
    }
    if (posicion == origen) {
      if (sucesos.isNotEmpty) return sucesos;
      return _informe('No hay espacio ${mirando.texto}.');
    }
    return [Suceso(Evento.poder, '$grito ${calor.frase}', origen), ...sucesos];
  }

  // --- Apoyo ---------------------------------------------------------------

  /// Coloca al héroe y resuelve lo que hay en la casilla.
  List<Suceso> _pisar(Casilla c) {
    posicion = c;
    version++;
    _verAlrededor();
    final sucesos = <Suceso>[];

    if (tesoros.remove(c)) {
      estrellas++;
      mana = min(manaMaximo, mana + 2);
      visitadas.clear();
      _recalcular();
      sucesos.add(
        Suceso(
          Evento.tesoro,
          '¡Encontraste ${estrellas.isEven ? 'un huevo' : 'un pollito'}! '
          'Llevas $estrellas de $totalTesoros.'
          '${tesoros.isEmpty ? ' Ahora la pista lleva a la puerta.' : ''}',
          c,
        ),
      );
    }
    marcadas.remove(c);
    if (monedas.remove(c)) {
      monedasHalladas++;
      sucesos.add(Suceso(Evento.moneda, '¡Una monedita!', c));
    }
    if (c == dondeEspecial) {
      dondeEspecial = null;
      especiales++;
      sucesos.add(
        Suceso(
          Evento.objeto,
          '¡${especial.nombre}! ${especial.poder}: ${especial.efecto}.',
          c,
        ),
      );
    }
    final objeto = objetos.remove(c);
    if (objeto != null) {
      objetosRecogidos++;
      inventario[objeto] = (inventario[objeto] ?? 0) + 1;
      sucesos.add(
        Suceso(
          Evento.objeto,
          '¡${objeto.nombre}! ${objeto.poder}: úsalo ya o guárdalo.',
          c,
        ),
      );
    }
    visitadas[c] = calor;

    if (c == puerta) {
      if (estrellas > 0) {
        ganada = true;
        sucesos.add(
          Suceso(Evento.gano, 'Saliste con $estrellas de $totalTesoros.', c),
        );
      } else {
        sucesos.add(
          Suceso(
            Evento.bloqueo,
            'La puerta se abre cuando encuentres al menos un huevo o pollito.',
          ),
        );
      }
    }
    return sucesos;
  }

  void _verAlrededor() {
    for (var y = -1; y <= 1; y++) {
      for (var x = -1; x <= 1; x++) {
        vistas.add(Casilla(posicion.x + x, posicion.y + y));
      }
    }
  }

  void _esconder(Random azar) {
    // Ni pegados al inicio ni en la última fila, que es la primera en cubrirse.
    final desdeInicio = _medir({inicio});
    final lugares = [
      for (final e in desdeInicio.entries)
        if (e.value >= 3 && e.key != puerta && e.key.y < filas - 1) e.key,
    ]..shuffle(azar);
    // Separados entre sí; si no caben, se va relajando la distancia.
    for (var minima = 4; tesoros.length < totalTesoros; minima--) {
      for (final c in lugares) {
        if (tesoros.length < totalTesoros &&
            !tesoros.contains(c) &&
            tesoros.every((t) => _distancia(t, c) >= minima)) {
          tesoros.add(c);
        }
      }
    }
    lugares.removeWhere(tesoros.contains);
    // Uno es siempre la debilidad del animal; el otro, al azar.
    final debilidad = zona.animal.debilidad;
    final otros = [...Objeto.values]
      ..remove(debilidad)
      ..shuffle(azar);
    final tipos = [debilidad, otros.first];
    for (var i = 0; i < 2; i++) {
      objetos[lugares[i]] = tipos[i];
    }
    lugares.removeWhere(objetos.containsKey);
    // El objeto especial sale en la mitad de las partidas, más o menos.
    if (azar.nextBool() && lugares.length > 3) {
      dondeEspecial = lugares.removeLast();
    }
    int rincon(Casilla c) => terrenoEn(c) == Terreno.arbusto
        ? 0
        : Direccion.values.where((d) => !libre(d.desde(c))).length >= 2
        ? 1
        : 2;
    lugares.sort((a, b) => rincon(a).compareTo(rincon(b)));
    monedas.addAll(lugares.take(1 + azar.nextInt(3)));
  }

  void _recalcular() {
    version++;
    _pasosPuerta = _medir({puerta});
    _pasos = tesoros.isEmpty ? _pasosPuerta : _medir(tesoros);
  }

  /// Recorrido en anchura: pasos mínimos desde cualquiera de los [origenes].
  Map<Casilla, int> _medir(
    Set<Casilla> origenes, {
    Set<Casilla> evita = const {},
  }) {
    final pasos = {for (final o in origenes) o: 0};
    final cola = [...origenes];
    for (var i = 0; i < cola.length; i++) {
      for (final d in Direccion.values) {
        final c = d.desde(cola[i]);
        if (libre(c) && !evita.contains(c) && !pasos.containsKey(c)) {
          pasos[c] = pasos[cola[i]]! + 1;
          cola.add(c);
        }
      }
    }
    return pasos;
  }

  /// Camino más corto entre dos casillas, ambas incluidas.
  List<Casilla> _camino(Casilla a, Casilla b) {
    final pasos = _medir({b}, evita: {puerta});
    final ruta = [a];
    while (ruta.last != b) {
      ruta.add(
        Direccion.values
            .map((d) => d.desde(ruta.last))
            .firstWhere((c) => pasos[c] == pasos[ruta.last]! - 1),
      );
    }
    return ruta;
  }

  String _rumbo() {
    for (final d in Direccion.values) {
      if (_pasos[d.desde(posicion)] == pasosRestantes - 1) {
        return '${tesoros.isEmpty ? 'La puerta queda' : 'Huele a plumitas'} '
            '${d.texto}.';
      }
    }
    return 'No huele a nada por aquí.';
  }

  String _dondeAnimal() {
    final a = animal;
    if (a == null) return 'El animal se fue a un lugar seguro.';
    final dx = a.posicion.x - posicion.x;
    final dy = a.posicion.y - posicion.y;
    final partes = [
      if (dy != 0) '${dy.abs()} ${dy < 0 ? 'arriba' : 'abajo'}',
      if (dx != 0) '${dx.abs()} a la ${dx < 0 ? 'izquierda' : 'derecha'}',
    ];
    return '${zona.animal.nombreInicial} está '
        '${partes.isEmpty ? 'aquí mismo' : partes.join(' y ')}.';
  }

  String _motivo(Casilla c) {
    if (!_dentro(c)) return 'Hasta aquí llega el camino.';
    if (cubierta(c)) return '${zona.region.peligro} cerró ese paso.';
    return terrenoEn(c) == Terreno.agua
        ? 'Hay agua ${mirando.texto}.'
        : 'Hay $nombreObstaculo ${mirando.texto}.';
  }

  static List<Suceso> _informe(String texto) => [Suceso(Evento.informe, texto)];

  static int _distancia(Casilla a, Casilla b) =>
      (a.x - b.x).abs() + (a.y - b.y).abs();

  static Terreno _marcar(void Function() guardar) {
    guardar();
    return Terreno.camino;
  }
}
