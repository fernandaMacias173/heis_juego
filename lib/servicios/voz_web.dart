import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// En web no se usa flutter_tts porque descarta los mensajes que llegan
/// mientras otro suena, y en el minijuego eso haría perder pistas.
class Voz {
  // Chrome puede cortar la lectura si nadie conserva la referencia.
  // ignore: unused_field
  web.SpeechSynthesisUtterance? _actual;

  Future<void> hablar(String texto, {required bool Function() vigente}) async {
    final sintetizador = web.window.speechSynthesis;
    final frase = web.SpeechSynthesisUtterance(texto)..lang = 'es-EC';
    // Las voces cargan de forma asíncrona: se buscan cada vez.
    final voz = _mejorVoz(sintetizador.getVoices().toDart);
    if (voz != null) {
      frase
        ..voice = voz
        ..lang = voz.lang;
    }
    _actual = frase;
    sintetizador
      ..cancel()
      ..speak(frase);
  }

  Future<void> callar() async => web.window.speechSynthesis.cancel();

  /// Prefiere español latino y voces instaladas, que funcionan sin internet.
  web.SpeechSynthesisVoice? _mejorVoz(List<web.SpeechSynthesisVoice> voces) {
    int puntos(web.SpeechSynthesisVoice v) =>
        (v.lang.startsWith('es-ES') ? 0 : 2) + (v.localService ? 1 : 0);
    final espanol = [
      for (final v in voces)
        if (v.lang.startsWith('es')) v,
    ]..sort((a, b) => puntos(b).compareTo(puntos(a)));
    return espanol.firstOrNull;
  }
}
