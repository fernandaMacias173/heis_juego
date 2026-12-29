import 'dart:convert';

import '../modelos/mundo.dart';

/// Avance de la aventura. Inmutable y fácil de guardar como texto.
class Progreso {
  const Progreso({
    this.estrellas = const {},
    this.inventario = const {},
    this.ventaja,
  });

  /// Mejor resultado (1 a 3) por número de nivel.
  final Map<int, int> estrellas;
  final Map<Objeto, int> inventario;
  final Ventaja? ventaja;

  int estrellasDe(int nivel) => estrellas[nivel] ?? 0;
  int get total => estrellas.values.fold(0, (a, b) => a + b);

  /// Basta una estrella en el nivel anterior.
  bool abierto(int nivel) => nivel == 0 || estrellasDe(nivel - 1) > 0;

  /// Registra una victoria; la ventaja usada se consume.
  Progreso conResultado(int nivel, int logradas, Map<Objeto, int> objetos) {
    final mejor = estrellasDe(nivel) > logradas ? estrellasDe(nivel) : logradas;
    return Progreso(
      estrellas: {...estrellas, nivel: mejor},
      inventario: {...objetos},
    );
  }

  Progreso conVentaja(Ventaja nueva) =>
      Progreso(estrellas: estrellas, inventario: inventario, ventaja: nueva);

  String aTexto() => jsonEncode({
    'estrellas': {for (final e in estrellas.entries) '${e.key}': e.value},
    'inventario': {for (final e in inventario.entries) e.key.name: e.value},
    'ventaja': ventaja?.name,
  });

  factory Progreso.deTexto(String? texto) {
    if (texto == null) return const Progreso();
    try {
      final datos = jsonDecode(texto) as Map<String, dynamic>;
      final objetos = Objeto.values.asNameMap();
      return Progreso(
        estrellas: {
          for (final e in (datos['estrellas'] as Map).entries)
            int.parse(e.key as String): e.value as int,
        },
        inventario: {
          for (final e in (datos['inventario'] as Map).entries)
            if (objetos[e.key] != null) objetos[e.key]!: e.value as int,
        },
        ventaja: Ventaja.values.asNameMap()[datos['ventaja']],
      );
    } on Object {
      return const Progreso(); // Datos dañados: se empieza de nuevo.
    }
  }
}
