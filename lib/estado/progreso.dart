import 'dart:convert';

import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../modelos/tienda.dart';

/// Metas con premio en monedas. Se calculan solo con el [Progreso].
enum Logro {
  primero('Primer rescate', 'Completa un refugio', 3),
  costa('Amigos de la Costa', 'Completa los 9 refugios de la Costa', 5),
  sierra('Amigos de la Sierra', 'Completa los 9 refugios de la Sierra', 5),
  amazonia('Amigos de la Amazonía', 'Completa los 9 de la Amazonía', 5),
  brillante('Ojos brillantes', 'Consigue 3 estrellas en 5 refugios', 5),
  elegante('A la moda', 'Compra 3 prendas', 3),
  todas('¡Nadie se quedó solo!', 'Consigue las 81 estrellas', 20);

  const Logro(this.nombre, this.meta, this.premio);

  final String nombre;
  final String meta;
  final int premio;

  bool cumplido(Progreso p) {
    bool region(int r) =>
        [for (var n = r * 9; n < r * 9 + 9; n++) p.estrellasDe(n)]
            .every((e) => e > 0);
    return switch (this) {
      primero => p.total > 0,
      costa => region(0),
      sierra => region(1),
      amazonia => region(2),
      brillante => p.estrellas.values.where((e) => e == 3).length >= 5,
      elegante => p.ropa.length >= 3,
      todas => p.total >= 81,
    };
  }
}

/// Todo el avance: niveles, bolsa, monedas, ropa y nombres. Es el mismo al
/// jugar solo y en sala. Inmutable y fácil de guardar como texto.
class Progreso {
  const Progreso({
    this.estrellas = const {},
    this.inventario = const {},
    this.ventaja,
    this.monedas = 0,
    this.especiales = const {},
    this.ropa = const {},
    this.puesta = const {},
    this.nombres = const {},
    this.logros = const {},
    this.regalo,
  });

  /// Mejor resultado (1 a 3) por número de nivel.
  final Map<int, int> estrellas;
  final Map<Objeto, int> inventario;
  final Ventaja? ventaja;
  final int monedas;
  final Map<Especial, int> especiales;

  /// Prendas compradas y las que lleva cada héroe.
  final Set<Prenda> ropa;
  final Map<Heroe, Set<Prenda>> puesta;

  /// Nombres personalizados.
  final Map<Heroe, String> nombres;

  /// Logros ya premiados.
  final Set<Logro> logros;

  /// Día (aaaa-mm-dd) del último regalo diario.
  final String? regalo;

  int estrellasDe(int nivel) => estrellas[nivel] ?? 0;
  int get total => estrellas.values.fold(0, (a, b) => a + b);
  String nombreDe(Heroe heroe) => nombres[heroe] ?? heroe.nombre;
  Set<Prenda> ropaDe(Heroe heroe) => puesta[heroe] ?? const {};

  /// Basta una estrella en el nivel anterior.
  bool abierto(int nivel) => nivel == 0 || estrellasDe(nivel - 1) > 0;

  Progreso con({
    Map<int, int>? estrellas,
    Map<Objeto, int>? inventario,
    Ventaja? ventaja,
    bool gastaVentaja = false,
    int? monedas,
    Map<Especial, int>? especiales,
    Set<Prenda>? ropa,
    Map<Heroe, Set<Prenda>>? puesta,
    Map<Heroe, String>? nombres,
    Set<Logro>? logros,
    String? regalo,
  }) => Progreso(
    estrellas: estrellas ?? this.estrellas,
    inventario: inventario ?? this.inventario,
    ventaja: gastaVentaja ? null : ventaja ?? this.ventaja,
    monedas: monedas ?? this.monedas,
    especiales: especiales ?? this.especiales,
    ropa: ropa ?? this.ropa,
    puesta: puesta ?? this.puesta,
    nombres: nombres ?? this.nombres,
    logros: logros ?? this.logros,
    regalo: regalo ?? this.regalo,
  );

  /// Registra una victoria; la ventaja usada se consume.
  Progreso conResultado(
    int nivel,
    int logradas,
    Map<Objeto, int> objetos, {
    bool gastaVentaja = true,
  }) {
    final mejor = estrellasDe(nivel) > logradas ? estrellasDe(nivel) : logradas;
    return con(
      estrellas: {...estrellas, nivel: mejor},
      inventario: {...objetos},
      gastaVentaja: gastaVentaja,
    );
  }

  Progreso conVentaja(Ventaja nueva) => con(ventaja: nueva);

  /// Cómo se vería [heroe] con [prenda] puesta, sin comprarla ni guardarla.
  Set<Prenda> probando(Heroe heroe, Prenda prenda) => {
    for (final p in ropaDe(heroe))
      if (p.enCabeza != prenda.enCabeza) p,
    prenda,
  };

  /// Pone o quita una prenda; reemplaza la que ocupaba el mismo lugar.
  Progreso conPrenda(Heroe heroe, Prenda prenda) {
    final actual = ropaDe(heroe);
    return con(
      puesta: {
        ...puesta,
        heroe: actual.contains(prenda)
            ? actual.difference({prenda})
            : probando(heroe, prenda),
      },
    );
  }

  static Map<String, V> _porNombre<K extends Enum, V>(Map<K, V> mapa) => {
    for (final e in mapa.entries) e.key.name: e.value,
  };

  String aTexto() => jsonEncode({
    'estrellas': {for (final e in estrellas.entries) '${e.key}': e.value},
    'inventario': _porNombre(inventario),
    'ventaja': ventaja?.name,
    'monedas': monedas,
    'especiales': _porNombre(especiales),
    'ropa': [for (final p in ropa) p.name],
    'puesta': {
      for (final e in puesta.entries)
        e.key.name: [for (final p in e.value) p.name],
    },
    'nombres': _porNombre(nombres),
    'logros': [for (final l in logros) l.name],
    'regalo': regalo,
  });

  /// Acepta también las partidas guardadas antes de que existiera la tienda.
  factory Progreso.deTexto(String? texto) {
    if (texto == null) return const Progreso();
    try {
      final datos = jsonDecode(texto) as Map<String, dynamic>;
      Map<K, V> mapa<K extends Enum, V>(String clave, List<K> valores) {
        final tipos = valores.asNameMap();
        return {
          for (final e in ((datos[clave] ?? const {}) as Map).entries)
            if (tipos[e.key] != null) tipos[e.key]!: e.value as V,
        };
      }

      Set<T> lista<T extends Enum>(Object? nombres, List<T> valores) => {
        for (final n in (nombres ?? const []) as List) ?valores.asNameMap()[n],
      };

      return Progreso(
        estrellas: {
          for (final e in (datos['estrellas'] as Map).entries)
            int.parse(e.key as String): e.value as int,
        },
        inventario: mapa('inventario', Objeto.values),
        ventaja: Ventaja.values.asNameMap()[datos['ventaja']],
        monedas: datos['monedas'] as int? ?? 0,
        especiales: mapa('especiales', Especial.values),
        ropa: lista(datos['ropa'], Prenda.values),
        puesta: {
          for (final e in mapa<Heroe, List>('puesta', Heroe.values).entries)
            e.key: lista(e.value, Prenda.values),
        },
        nombres: mapa('nombres', Heroe.values),
        logros: lista(datos['logros'], Logro.values),
        regalo: datos['regalo'] as String?,
      );
    } on Object {
      return const Progreso(); // Datos dañados: se empieza de nuevo.
    }
  }
}
