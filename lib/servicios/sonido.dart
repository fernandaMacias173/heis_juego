import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Efecto {
  paso,
  tesoro,
  objeto,
  golpe,
  mareo,
  poder,
  alerta,
  victoria,
  moneda,
  hojas,
  gavilan,
}

/// Efectos cortos. Un reproductor por efecto, creado la primera vez.
class Sonido {
  final _reproductores = <Efecto, AudioPlayer>{};

  Future<void> tocar(Efecto efecto) async {
    try {
      final r = _reproductores[efecto] ??= AudioPlayer()
        // Sin pedir el foco de audio, para no cortar la voz ni la música.
        ..setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build(),
        );
      await r.stop();
      await r.play(AssetSource('sonidos/${efecto.name}.wav'));
    } catch (e) {
      debugPrint('Sonido no disponible: $e');
    }
  }
}

/// Para las pruebas.
class SonidoMudo extends Sonido {
  @override
  Future<void> tocar(Efecto efecto) async {}
}
