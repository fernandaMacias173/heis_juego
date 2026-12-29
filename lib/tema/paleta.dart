import 'package:material_ui/material_ui.dart';

import '../modelos/mundo.dart';

/// Colores del tablero. Cada región tiene los suyos; el alto contraste usa
/// siempre la vista nocturna.
class Paleta {
  const Paleta({
    required this.suelo,
    required this.obstaculo,
    required this.arbusto,
    required this.agua,
    required this.puente,
    required this.trazo,
    required this.peligro,
    required this.espuma,
  });

  final Color suelo, obstaculo, arbusto, agua, puente, trazo;

  /// Pared que avanza y su borde.
  final Color peligro, espuma;

  static const _costa = Paleta(
    suelo: Color(0xFFF3DC9B),
    obstaculo: Color(0xFFA0826D),
    arbusto: Color(0xFF5E9E4A),
    agua: Color(0xFF45B8D8),
    puente: Color(0xFFB9793F),
    trazo: Color(0xFF4A3420),
    peligro: Color(0xFF1C7FA8),
    espuma: Color(0xFFE6FAFF),
  );
  static const _sierra = Paleta(
    suelo: Color(0xFFC3CF8F),
    obstaculo: Color(0xFF7B7F92),
    arbusto: Color(0xFF8A9A3C),
    agua: Color(0xFF6FA9D6),
    puente: Color(0xFFA97C50),
    trazo: Color(0xFF33383F),
    peligro: Color(0xFFDDE5EE),
    espuma: Color(0xFF8C9AAE),
  );
  static const _amazonia = Paleta(
    suelo: Color(0xFF86C46C),
    obstaculo: Color(0xFF2F7D46),
    arbusto: Color(0xFF4FA83F),
    agua: Color(0xFF3F9C93),
    puente: Color(0xFF9A6A3A),
    trazo: Color(0xFF163322),
    peligro: Color(0xFF27304F),
    espuma: Color(0xFF9DB4E8),
  );
  static const _cueva = Paleta(
    suelo: Color(0xFF8A7F98),
    obstaculo: Color(0xFF453D54),
    arbusto: Color(0xFF5C8F6E),
    agua: Color(0xFF35568C),
    puente: Color(0xFFA9835A),
    trazo: Color(0xFF17121F),
    peligro: Color(0xFF2A3F6E),
    espuma: Color(0xFFB9CCF5),
  );

  /// Vista nocturna de Doki y el Gatito: azules y amarillos sobre fondo
  /// oscuro, como los dos tipos de cono que tienen perros y gatos.
  static const nocturna = Paleta(
    suelo: Color(0xFF0B1026),
    obstaculo: Color(0xFFFFD93B),
    arbusto: Color(0xFF4F6FD0),
    agua: Color(0xFF2F6BDE),
    puente: Color(0xFFFFF1A8),
    trazo: Color(0xFF9CC9FF),
    peligro: Color(0xFF9CC9FF),
    espuma: Color(0xFFFFFFFF),
  );

  static Paleta elegir(
    Region region, {
    required bool cueva,
    required bool contraste,
  }) {
    if (contraste) return nocturna;
    if (cueva) return _cueva;
    return switch (region) {
      Region.costa => _costa,
      Region.sierra => _sierra,
      Region.amazonia => _amazonia,
    };
  }
}
