import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../modelos/modo_acceso.dart';
import 'sonido.dart';
import 'voz.dart';

/// Canal único de avisos: cada mensaje sale a la vez como voz, subtítulo y,
/// si se pide, vibración. Así ningún aviso depende de un solo sentido.
class GuiaService {
  GuiaService({Sonido? sonido}) : _sonido = sonido ?? Sonido();

  final _voz = Voz();
  final Sonido _sonido;
  int _pulsoActual = 0;

  ModoAcceso _modo = ModoAcceso.estandar;

  /// Con TalkBack activo la app no habla: el lector ya lee el subtítulo, que
  /// está marcado como región viva. Evita dos voces a la vez.
  bool lectorPantalla = false;

  final vozActiva = ValueNotifier(true);
  final efectosActivos = ValueNotifier(true);
  final subtitulo = ValueNotifier('');

  void usarModo(ModoAcceso modo) {
    _modo = modo;
    vozActiva.value = modo.voz;
    efectosActivos.value = modo.efectos;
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

  void alternarEfectos() {
    efectosActivos.value = !efectosActivos.value;
    tocar(Efecto.objeto);
  }

  Future<void> tocar(Efecto efecto) async {
    if (efectosActivos.value) await _sonido.tocar(efecto);
  }

  /// Con [forzar] habla aunque la voz esté apagada: se usa en la primera
  /// pantalla, donde quien toca una opción accesible necesita escucharla.
  Future<void> decir(String texto, {bool forzar = false}) async {
    subtitulo.value = texto;
    if (!(vozActiva.value || forzar) || lectorPantalla) return;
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
