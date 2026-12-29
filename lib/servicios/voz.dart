/// Voz del dispositivo: `flutter_tts` en Android y la API del navegador en web.
library;

export 'voz_movil.dart' if (dart.library.js_interop) 'voz_web.dart';
