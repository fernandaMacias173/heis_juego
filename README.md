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

En la sala se juega por turnos en un mismo dispositivo: se agregan hasta 3
amigos, todos empiezan sin objetos guardados y al final de cada refugio sale el
podio. El orden y los premios están en `modelos/podio.dart`.

`SalaLocalService` guarda las salas en memoria, solo en un dispositivo. Para
jugar en línea hay que implementar `SalaService`, cambiarlo en `main.dart` y
sincronizar también los resultados de cada turno.
