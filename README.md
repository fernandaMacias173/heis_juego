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

## Pruebas y sprites

```
flutter test
python tools/generar_sprites.py   # requiere Pillow
```

## Estructura de lib/

- `juego/`: reglas del minijuego, sin interfaz
- `modelos/`: modos de accesibilidad, héroes y sala
- `servicios/`: voz, vibración, subtítulos y salas
- `estado/`: perfil y sala actual
- `pantallas/`, `widgets/`, `tema/`: interfaz

## Multijugador

`SalaLocalService` guarda las salas en memoria, solo en un dispositivo. Para
jugar en línea hay que implementar `SalaService`, cambiarlo en `main.dart` y
sincronizar también las posiciones en el tablero.
