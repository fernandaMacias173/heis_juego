# Heis: aventura por Ecuador

Juego inclusivo en Flutter para Android y Chrome.

## Ejecutar

```
flutter pub get
flutter run -d chrome
flutter devices                 # copia el id del teléfono
flutter run --release -d <id>
flutter build apk --release --target-platform android-arm64,android-arm
```

## Pruebas y recursos

```
flutter test
python tools/generar_sprites.py   # requiere Pillow
python tools/generar_sonidos.py
```

## Estructura de lib/

- `juego/partida.dart`: motor único del minijuego, sin interfaz
- `juego/catalogo.dart`: los 27 niveles, solo datos
- `modelos/`: modos, héroes, regiones, animales, objetos, tienda y sala
- `servicios/`: voz, efectos, vibración, subtítulos y salas
- `estado/`: perfil, progreso, monedas, logros, récords y sala actual
- `pantallas/`, `widgets/`, `tema/`: interfaz

Para cambiar un nivel, edita su mapa en `catalogo.dart` y ejecuta
`flutter test test/catalogo_test.dart`: comprueba que se pueda completar.
La debilidad de cada animal está en `modelos/mundo.dart`; la guía se actualiza
sola. Los precios, la ropa y los objetos especiales están en
`modelos/tienda.dart`; ahí también se ajusta dónde va cada prenda según la vista
(frente, lado o espalda). La dificultad de cada modo está en `Reglas.para`, en `partida.dart`.

## Teclado en Chrome

Flechas: mover. A: atacar. H: habilidad. 1, 2, 3: objetos. 4: objeto
especial del héroe. P: pausa. D: dónde estoy.

## Multijugador

Hay dos clases de sala:

- **En línea:** cada quien en su teléfono, con un código de 4 letras. Usa
  Firebase (`servicios/sala_firestore_service.dart`). Cada uno juega el refugio
  cuando quiere; el podio se completa y los premios se reparten cuando terminan
  todos. Jugar otra vez el mismo refugio es una carrera nueva.
- **Por turnos:** un solo teléfono, sin internet (`SalaLocalService`). Se
  agregan hasta 3 amigos y al final sale el podio.

En ambas todos empiezan sin objetos guardados. El orden y los premios están en
`modelos/podio.dart`. Mientras `servicios/firebase_opciones.dart` esté vacío,
solo aparece la sala por turnos.

De cada jugador se suben el apodo, el personaje, la ropa y sus resultados.
Nunca el correo ni el modo de accesibilidad.

### Configurar Firebase

1. En https://console.firebase.google.com crea un proyecto (Analytics no hace
   falta) con el plan gratuito Spark.
2. **Authentication > Sign-in method**: activa **Anónimo**.
3. **Firestore Database > Crear base de datos**: edición Standard, id
   `(default)`, una ubicación cercana (no se puede cambiar después) y modo de
   producción.
4. **Firestore > Reglas**: pega el contenido de `firestore.rules` y publica.
5. **Configuración del proyecto > Tus apps**: agrega una app **Web** y una
   **Android** con el paquete `com.heisjuego.heis_juego`.
6. Copia los datos a `lib/servicios/firebase_opciones.dart`. Los de Android
   están dentro de `google-services.json`, que no hace falta guardar aquí.

Esos datos no son secretos: lo que protege las salas son las reglas.

### Probar sin tocar el proyecto real

```
firebase emulators:start --project demo-heis --only auth,firestore
flutter run -d chrome --dart-define=EMULADOR=true
```
