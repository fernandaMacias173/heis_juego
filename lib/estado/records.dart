import 'dart:convert';
import 'dart:math';

/// Tiempo (milisegundos) y puntos de un refugio.
class Marca {
  const Marca({required this.tiempo, required this.puntos});

  final int tiempo;
  final int puntos;

  int get _segundos => tiempo ~/ 1000;

  /// Minutos y segundos, como 1:05.
  String get reloj =>
      '${_segundos ~/ 60}:${'${_segundos % 60}'.padLeft(2, '0')}';

  /// Para la voz, que lee mal «1:05».
  String get hablada {
    final minutos = _segundos ~/ 60;
    return '${minutos > 0 ? '$minutos min y ' : ''}${_segundos % 60} segundos, '
        '$puntos puntos';
  }
}

/// Qué se superó respecto a la marca anterior del mismo perfil.
class Mejora {
  const Mejora({this.tiempo = false, this.puntos = false});

  final bool tiempo;
  final bool puntos;

  bool get hay => tiempo || puntos;
}

/// Mejores marcas de cada perfil de este dispositivo. El mejor tiempo y la
/// mejor puntuación pueden venir de partidas distintas.
class Records {
  const Records([this._marcas = const {}]);

  final Map<String, Map<int, Marca>> _marcas;

  Marca? de(String perfil, int nivel) => _marcas[perfil]?[nivel];

  int total(String perfil) =>
      (_marcas[perfil]?.values ?? const []).fold(0, (a, m) => a + m.puntos);

  /// Perfiles con alguna marca, de mayor a menor puntuación total.
  List<String> get perfiles =>
      _marcas.keys.toList()..sort((a, b) => total(b).compareTo(total(a)));

  /// Perfil con más puntos en un refugio, si alguien lo ha jugado.
  String? lider(int nivel) {
    String? mejor;
    for (final perfil in _marcas.keys) {
      final marca = de(perfil, nivel);
      if (marca != null &&
          (mejor == null || marca.puntos > de(mejor, nivel)!.puntos)) {
        mejor = perfil;
      }
    }
    return mejor;
  }

  /// La primera vez no hay récord que batir, así que no cuenta como mejora.
  Mejora comparar(String perfil, int nivel, Marca nueva) {
    final vieja = de(perfil, nivel);
    if (vieja == null) return const Mejora();
    return Mejora(
      tiempo: nueva.tiempo < vieja.tiempo,
      puntos: nueva.puntos > vieja.puntos,
    );
  }

  Records con(String perfil, int nivel, Marca nueva) {
    final vieja = de(perfil, nivel) ?? nueva;
    return Records({
      ..._marcas,
      perfil: {
        ...?_marcas[perfil],
        nivel: Marca(
          tiempo: min(vieja.tiempo, nueva.tiempo),
          puntos: max(vieja.puntos, nueva.puntos),
        ),
      },
    });
  }

  String aTexto() => jsonEncode({
    for (final p in _marcas.entries)
      p.key: {
        for (final m in p.value.entries)
          '${m.key}': [m.value.tiempo, m.value.puntos],
      },
  });

  factory Records.deTexto(String? texto) {
    if (texto == null) return const Records();
    try {
      return Records({
        for (final p in (jsonDecode(texto) as Map<String, dynamic>).entries)
          p.key: {
            for (final m in (p.value as Map<String, dynamic>).entries)
              int.parse(m.key): Marca(
                tiempo: (m.value as List)[0] as int,
                puntos: (m.value as List)[1] as int,
              ),
          },
      });
    } on Object {
      return const Records(); // Datos dañados: se empieza de nuevo.
    }
  }
}
