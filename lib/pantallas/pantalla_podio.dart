import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../estado/progreso.dart';
import '../modelos/podio.dart';
import '../modelos/sala.dart';
import '../modelos/tienda.dart';
import '../servicios/sonido.dart';
import '../tema/movil.dart';
import '../widgets/heroe_vestido.dart';
import '../widgets/jugar_juntos.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';

/// Resultados de la sala al terminar un refugio. Devuelve 'siguiente', 'otra'
/// o 'mapa'. No tiene destellos: los escalones suben una vez, despacio, y en
/// Visual suave aparecen ya quietos.
class PantallaPodio extends StatefulWidget {
  const PantallaPodio({
    super.key,
    required this.refugio,
    required this.puestos,
    this.haySiguiente = false,
    this.logros = const [],
    this.clave,
    this.soloVer = false,
  });

  final String refugio;
  final List<Puesto> puestos;
  final bool haySiguiente;
  final List<Logro> logros;

  /// Carrera de una sala en línea: el podio se actualiza a medida que terminan
  /// los demás.
  final String? clave;

  /// Abierto desde el mapa, sin acabar de jugar.
  final bool soloVer;

  @override
  State<PantallaPodio> createState() => _PantallaPodioState();
}

class _PantallaPodioState extends State<PantallaPodio> {
  /// Se conserva aunque se salga de la sala con el podio abierto.
  Sala? _sala;
  final _anunciados = <String>{};
  bool _dicho = false;

  bool get _completo => _sala?.completa(widget.clave!) ?? true;
  List<Puesto> get _puestos => _sala?.puestos(widget.clave!) ?? widget.puestos;
  List<Jugador> get _faltan => _sala?.faltan(widget.clave!) ?? const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.clave != null) _sala = AppScope.of(context).sala ?? _sala;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _anunciar();
    });
  }

  /// Dice el podio completo una vez; antes, solo quién va terminando.
  void _anunciar() {
    if (_dicho) return;
    final guia = AppScope.leer(context).guia;
    final primera = _anunciados.isEmpty;
    final nuevos = [
      for (final p in _puestos)
        if (_anunciados.add(p.resultado.jugador.id)) p,
    ];
    if (_completo) {
      _dicho = true;
      if (!primera) {
        guia.tocar(Efecto.victoria);
        guia.vibrar(3);
      }
      guia.decir(
        [
          'Podio de ${widget.refugio}.',
          for (final p in _puestos) _resumen(p),
          for (final l in widget.logros)
            'Logro: ${l.nombre}, más ${l.premio} monedas.',
        ].join(' '),
      );
    } else if (nuevos.isNotEmpty) {
      if (!primera) guia.vibrar(2);
      guia.decir(
        [
          for (final p in nuevos) _avance(p),
          _espera,
          if (primera)
            for (final l in widget.logros)
              'Logro: ${l.nombre}, más ${l.premio} monedas.',
        ].join(' '),
      );
    }
  }

  static String _avance(Puesto p) {
    final marca = p.resultado.marca;
    final nombre = p.resultado.jugador.nombre;
    return marca == null
        ? '$nombre no terminó esta vez.'
        : '$nombre terminó: ${marca.hablada}.';
  }

  String get _espera {
    final faltan = _faltan.map((j) => j.nombre).toList();
    if (faltan.isEmpty) {
      return 'Aún no hay con quién competir. Comparte el código '
          '${_sala!.codigo} con un amigo.';
    }
    return 'Podio provisional: falta${faltan.length > 1 ? 'n' : ''} '
        '${faltan.join(', ')}. Los premios se reparten al final.';
  }

  String _resumen(Puesto p) {
    final nombre = p.resultado.jugador.nombre;
    if (!p.termino) return '$nombre no terminó esta vez.';
    return '${_gana(p) ? '¡Ganador! ' : ''}Lugar ${p.lugar}: $nombre, '
        '${p.resultado.marca!.hablada}'
        '${_bono(p) > 0 ? ', más ${p.bono} monedas de premio' : ''}.';
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final nivel = Sala.leerClave(widget.clave ?? '')?.$1;
    final juntos = estado.juntos && nivel != null && !widget.soloVer;
    // En grupo, el creador elige la próxima y los demás la esperan aquí.
    final invitado = juntos && !estado.soyAnfitrion;
    void salir(String opcion) {
      if (juntos && opcion != 'mapa') {
        jugarJuntos(context, opcion == 'siguiente' ? nivel + 1 : nivel);
      } else {
        Navigator.pop(context, opcion);
      }
    }

    final monedas = AppScope.of(context).progreso.monedas;
    final puestos = _puestos;
    final enPodio = [
      for (final p in puestos)
        if (p.termino) p,
    ];
    final apaisado = esApaisado(context);
    final arriba = <Widget>[
      Text(
        widget.refugio,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      if (!_completo)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.hourglass_top),
              const SizedBox(width: 8),
              Flexible(
                child: Text(_espera, style: const TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      if (enPodio.isEmpty && _completo)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'Esta vez nadie llegó a la puerta. ¡A intentarlo otra '
            'vez!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
        )
      else if (enPodio.isNotEmpty)
        // La lista de abajo dice lo mismo a los lectores de pantalla.
        ExcludeSemantics(child: _podio(enPodio)),
    ];
    final abajo = <Widget>[
      for (final p in puestos) _fila(p),
      const SizedBox(height: 4),
      Text(
        'Monedas en este dispositivo: $monedas',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      for (final l in widget.logros)
        Text(
          'Logro: ${l.nombre} (+${l.premio} monedas)',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16),
        ),
      const SizedBox(height: 12),
      if (invitado)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${estado.sala!.anfitrion.nombre} elige la próxima partida. '
            'Empezará sola.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      if (!widget.soloVer && !invitado) ...[
        if (widget.haySiguiente) ...[
          OutlinedButton(
            onPressed: () => salir('otra'),
            child: const Text('Revancha en este refugio'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          onPressed: () => salir('mapa'),
          child: const Text('Ir al mapa'),
        ),
      ],
    ];
    final boton = Padding(
      padding: apaisado
          ? const EdgeInsets.fromLTRB(8, 4, 14, 6)
          : const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          autofocus: true,
          onPressed: () => salir(
            widget.soloVer || invitado
                ? 'mapa'
                : widget.haySiguiente
                ? 'siguiente'
                : 'otra',
          ),
          child: Text(
            widget.soloVer || invitado
                ? 'Volver al mapa'
                : widget.haySiguiente
                ? 'Siguiente refugio'
                : 'Revancha en este refugio',
          ),
        ),
      ),
    );
    // Con el teléfono acostado, el podio va al lado de los resultados.
    if (apaisado) {
      return PantallaBase(
        titulo: 'Podio de la sala',
        anchoMaximo: 960,
        child: Row(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 0, 8, 8),
                children: arriba,
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(8, 4, 14, 8),
                      children: abajo,
                    ),
                  ),
                  boton,
                ],
              ),
            ),
          ],
        ),
      );
    }
    return PantallaBase(
      titulo: 'Podio de la sala',
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              children: [...arriba, const SizedBox(height: 12), ...abajo],
            ),
          ),
          boton,
        ],
      ),
    );
  }

  /// El primero al centro: 2.º, 1.º, 3.º y 4.º.
  Widget _podio(List<Puesto> enPodio) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final i in const [1, 0, 2, 3])
              if (i < enPodio.length) Expanded(child: _escalon(enPodio[i])),
          ],
        ),
      ),
    ),
  );

  /// El premio no se muestra hasta que es definitivo.
  int _bono(Puesto p) => _completo ? p.bono : 0;

  /// Quien va primero solo gana cuando ya terminaron todos.
  bool _gana(Puesto p) => _completo && p.gano;

  Widget _escalon(Puesto p) {
    final colores = Theme.of(context).colorScheme;
    final alto = const [104.0, 78.0, 58.0, 42.0][p.lugar - 1];
    final quieto = MediaQuery.disableAnimationsOf(context);
    final lado = _gana(p) ? 76.0 : 58.0;
    return Padding(
      key: ValueKey(p.resultado.jugador.id),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_gana(p)) ...[
            Icon(Icons.emoji_events, size: 34, color: colores.primary),
            const FittedBox(
              child: Text(
                '¡Ganador!',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ),
          ],
          SizedBox(height: lado * .36), // Lugar para los gorros.
          HeroeVestido(
            p.resultado.jugador.heroe,
            lado: lado,
            fase: p.lugar * .25,
            ropa: p.resultado.jugador.ropa,
          ),
          TweenAnimationBuilder(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: quieto
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, avance, hijo) =>
                SizedBox(height: alto * avance, child: hijo),
            child: Container(
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _gana(p) ? colores.primary : colores.primaryContainer,
                border: Border.all(color: colores.primary, width: 2),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(10),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${p.lugar}.º',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: _gana(p)
                        ? colores.onPrimary
                        : colores.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            p.resultado.jugador.nombre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _fila(Puesto p) {
    final colores = Theme.of(context).colorScheme;
    final r = p.resultado;
    final marca = r.marca;
    final halladas = r.monedas == 1 ? '1 moneda' : '${r.monedas} monedas';
    return Semantics(
      label: '${_resumen(p)} Encontró $halladas.',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: _gana(p) ? colores.primaryContainer : colores.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _gana(p) ? colores.primary : colores.outline,
            width: _gana(p) ? 3 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    marca == null
                        ? r.jugador.nombre
                        : '${p.lugar}.º ${r.jugador.nombre}'
                              '${_gana(p) ? ' · ¡Ganador!' : ''}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    marca == null
                        ? 'No terminó esta vez'
                        : '${marca.puntos} pts · Tiempo ${marca.reloj}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (marca != null)
                    Text(
                      'Huevos y pollitos: ${r.tesoros} · Objetos: ${r.objetos}',
                      style: TextStyle(color: colores.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PixelSprite(spriteMoneda, lado: 24),
                    const SizedBox(width: 4),
                    Text(
                      '+${r.monedas}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                if (_bono(p) > 0)
                  Text(
                    'Premio +${_bono(p)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: colores.primary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
