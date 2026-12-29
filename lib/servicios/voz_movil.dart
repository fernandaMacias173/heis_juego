import 'package:flutter_tts/flutter_tts.dart';

class Voz {
  final _tts = FlutterTts();
  Future<void>? _preparacion;

  /// Interrumpe lo que esté sonando y lee [texto]. Si mientras se prepara deja
  /// de estar vigente (llegó otro mensaje), no lo lee.
  Future<void> hablar(String texto, {required bool Function() vigente}) async {
    await (_preparacion ??= _preparar());
    await _tts.stop();
    if (vigente()) await _tts.speak(texto);
  }

  Future<void> callar() async => _tts.stop();

  /// Elige la voz en español más cercana a Ecuador que tenga el dispositivo.
  Future<void> _preparar() async {
    for (final idioma in ['es-EC', 'es-US', 'es-MX', 'es-ES']) {
      if (await _tts.isLanguageAvailable(idioma) == true) {
        await _tts.setLanguage(idioma);
        break;
      }
    }
    await _tts.setSpeechRate(0.5); // Velocidad normal en Android.
  }
}
