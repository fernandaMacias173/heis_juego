import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../modelos/modo_acceso.dart';
import 'voz.dart';

/// Canal único de avisos: cada mensaje sale a la vez como voz, subtítulo y,
/// si se pide, vibración. Así ningún aviso depende de un solo sentido.
class GuiaService {
  final _voz = Voz();
  int _pulsoActual = 0;

  ModoAcceso _modo = ModoAcceso.estandar;

  /// Con TalkBack activo la app no habla: el lector ya lee el subtítulo, que
  /// está marcado como región viva. Evita dos voces a la vez.
  bool lectorPantalla = false;

  final vozActiva = ValueNotifier(true);
  final subtitulo = ValueNotifier('');

  void usarModo(ModoAcceso modo) {
    _modo = modo;
    vozActiva.value = modo.voz;
    if (!modo.voz) callar();
  }

  void alternarVoz() {
    vozActiva.value = !vozActiva.value;
    if (vozActiva.value) {
      decir('Voz activada');
    } else {
      callar();
      subtitulo.value = 'Voz desactivada';
    }
  }

  Future<void> decir(String texto) async {
    subtitulo.value = texto;
    if (!vozActiva.value || lectorPantalla) return;
    try {
      await _voz.hablar(texto, vigente: () => subtitulo.value == texto);
    } catch (e) {
      // Sin motor de voz el juego sigue con subtítulos y vibración.
      debugPrint('Voz no disponible: $e');
    }
  }

  Future<void> callar() async {
    try {
      await _voz.callar();
    } catch (e) {
      debugPrint('Voz no disponible: $e');
    }
  }

  /// Vibración progresiva: de 1 a 5 pulsos, cada vez más intensos.
  Future<void> vibrar(int nivel) async {
    final turno = ++_pulsoActual;
    for (var i = 0; i < nivel; i++) {
      if (turno != _pulsoActual) return; // Llegó una vibración más nueva.
      if (_modo.vibracionFuerte || nivel >= 4) {
        await HapticFeedback.heavyImpact();
      } else if (nivel >= 3) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
      if (i < nivel - 1) {
        await Future<void>.delayed(const Duration(milliseconds: 130));
      }
    }
  }
}
