import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

// Datos de tu proyecto de Firebase. Se copian de Firebase Console >
// Configuración del proyecto > General > Tus apps (pasos en el README).
//
// No son contraseñas: viajan dentro de cualquier app o página que use
// Firebase. Lo que protege los datos son las reglas de firestore.rules.
const _proyecto = 'heis-juego'; // projectId
const _remitente = '869141349540'; // messagingSenderId (o project_number)

const _claveWeb =
    'AIzaSyBHZ1oU24KXH9IssRlDDZbbTqzKR1qqu8E'; // apiKey de la app web
const _appWeb = '1:869141349540:web:0f0c3ecd0bc126f4dc5231'; // appId de la app web, 1:...:web:...

const _claveAndroid = 'AIzaSyDkXE2xu8cjwkwDMCuWwINujmGmWyKswP0'; // current_key de google-services.json
const _appAndroid = '1:869141349540:android:1659a13d65793b97dc5231'; // mobilesdk_app_id, 1:...:android:...

/// Para probar con el emulador: `--dart-define=EMULADOR=true`.
const usarEmulador = bool.fromEnvironment('EMULADOR');

/// Datos de esta plataforma, o `null` si aún no se han llenado: entonces el
/// juego solo ofrece las salas por turnos.
FirebaseOptions? get opcionesFirebase {
  if (usarEmulador) {
    return const FirebaseOptions(
      apiKey: 'demo',
      appId: '1:1:web:1',
      messagingSenderId: '1',
      projectId: 'demo-heis',
    );
  }
  final (clave, app) = kIsWeb
      ? (_claveWeb, _appWeb)
      : defaultTargetPlatform == TargetPlatform.android
      ? (_claveAndroid, _appAndroid)
      : ('', '');
  if ([_proyecto, _remitente, clave, app].any((d) => d.isEmpty)) return null;
  return FirebaseOptions(
    apiKey: clave,
    appId: app,
    messagingSenderId: _remitente,
    projectId: _proyecto,
  );
}
