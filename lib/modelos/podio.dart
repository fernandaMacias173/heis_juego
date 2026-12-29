import '../estado/records.dart';
import 'sala.dart';

/// Monedas extra por quedar primero y segundo. Un refugio da de 1 a 3, así que
/// el premio se nota sin vaciar la tienda en una tarde.
const bonosPodio = [3, 2];

/// Lo que hizo un jugador de la sala en su turno.
class Resultado {
  const Resultado({
    required this.jugador,
    this.marca,
    this.tesoros = 0,
    this.objetos = 0,
    this.monedas = 0,
  });

  final Jugador jugador;

  /// Puntos y tiempo; `null` si no llegó a la puerta.
  final Marca? marca;
  final int tesoros;
  final int objetos;

  /// Las que encontró en su turno. Son suyas quede en el lugar que quede.
  final int monedas;
}

class Puesto {
  const Puesto(this.lugar, this.resultado);

  /// Desde 1.
  final int lugar;
  final Resultado resultado;

  bool get termino => resultado.marca != null;
  bool get gano => termino && lugar == 1;
  int get bono =>
      termino && lugar <= bonosPodio.length ? bonosPodio[lugar - 1] : 0;
}

/// Ordena por puntos y, si empatan, por menor tiempo. Quienes empatan en todo
/// comparten lugar y premio. Quien no terminó va al final.
List<Puesto> clasificar(List<Resultado> resultados) {
  int comparar(Resultado a, Resultado b) {
    final (x, y) = (a.marca, b.marca);
    if (x == null || y == null) {
      return (x == null ? 1 : 0) - (y == null ? 1 : 0);
    }
    final porPuntos = y.puntos.compareTo(x.puntos);
    return porPuntos != 0 ? porPuntos : x.tiempo.compareTo(y.tiempo);
  }

  final orden = [...resultados]..sort(comparar);
  return [
    for (final r in orden)
      Puesto(orden.indexWhere((otro) => comparar(otro, r) == 0) + 1, r),
  ];
}
