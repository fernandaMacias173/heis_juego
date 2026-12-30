import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../estado/records.dart';
import '../juego/catalogo.dart';
import '../juego/partida.dart';
import '../modelos/heroe.dart';
import '../estado/progreso.dart';
import '../modelos/mundo.dart';
import '../modelos/podio.dart';
import '../modelos/sala.dart';
import '../modelos/tienda.dart';
import '../servicios/sonido.dart';
import '../tema/movil.dart';
import '../widgets/cuenta_atras.dart';
import '../widgets/escena.dart';
import '../widgets/estrellas.dart';
import '../widgets/formas_calor.dart';
import '../widgets/heroe_vestido.dart';
import '../widgets/paisaje.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/tocable.dart';
import '../widgets/vivo.dart';
import 'pantalla_comic.dart';
import 'pantalla_guia.dart';
import 'pantalla_podio.dart';

/// Un refugio en juego. Es la misma pantalla para los 27: todo lo que cambia
/// viene del catálogo.
class PantallaJuego extends StatefulWidget {
  const PantallaJuego({
    super.key,
    required this.nivel,
    this.azar,
    this.clave,
    this.cuenta,
  });

  final int nivel;

  /// Carrera de la sala en línea; sin ella, la próxima mía en este refugio.
  final String? clave;

  /// Salida en grupo: en vez de la presentación, corre esta cuenta atrás.
  final CuentaAtras? cuenta;

  /// Permite fijar los escondites en las pruebas.
  final Random? azar;

  @override
  State<PantallaJuego> createState() => _PantallaJuegoState();
}

class _PantallaJuegoState extends State<PantallaJuego>
    with WidgetsBindingObserver {
  static const _pulso = 100; // Milisegundos entre pasos del motor.

  late final AppEstado _estado = AppScope.leer(context);
  late int _nivel = widget.nivel;
  late Partida _partida = _nuevaPartida();
  final _escena = GlobalKey<EscenaState>();
  Timer? _motor;
  Timer? _ocultarAviso;
  bool _enPausa = true;
  bool _visionAnimal = false;
  String? _aviso;
  int _fraseGavilan = 0;

  /// Cada quien en su teléfono: aquí solo juega uno y el podio es compartido.
  late final bool _enLinea = _estado.sala?.enLinea ?? false;

  /// Quienes compiten en este teléfono. Vacía al jugar solo o con la sala por
  /// turnos sin nadie más: ahí no hay podio.
  late final List<Jugador> _ronda = switch (_estado.sala?.jugadores) {
    _ when _enLinea => [_estado.yo],
    final j? when j.length > 1 => j,
    _ => const [],
  };

  /// Mi carrera en la sala y quiénes ya la terminaron.
  String? _clave;
  Set<String> _llegaron = const {};
  final _llegada = ValueNotifier<String?>(null);
  Timer? _ocultarLlegada;
  late CuentaAtras? _cuenta = widget.cuenta;

  int _indice = 0;
  int _monedasTurno = 0;
  final _resultados = <Resultado>[];

  Jugador? get _turno => _ronda.isEmpty ? null : _ronda[_indice];

  /// En la sala todos empiezan igual: sin objetos guardados ni ventajas.
  Partida _nuevaPartida() {
    final heroe = _turno?.heroe ?? _estado.heroe;
    final progreso = _turno == null ? _estado.progreso : const Progreso();
    return Partida(
      zona: zonaDe(_nivel),
      refugio: refugioDe(_nivel),
      heroe: heroe,
      reglas: Reglas.para(_estado.modo, pared: _estado.pared),
      ventaja: progreso.ventaja,
      inventario: progreso.inventario,
      especiales: progreso.especiales[Especial.de(heroe)] ?? 0,
      azar: widget.azar,
    );
  }

  bool get _puedeVerDeNoche =>
      _partida.refugio.esCueva && _partida.heroe.visionAnimal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _motor = Timer.periodic(
      const Duration(milliseconds: _pulso),
      (_) => _latido(),
    );
    if (_enLinea) {
      _clave = widget.clave ?? _proximaClave();
      _llegaron = _terminaron();
      _estado.avisoEnPartida = _avisarArriba;
      _estado.addListener(_mirarRivales);
    }
    _cuenta?.addListener(_contar);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _cuenta == null ? _presentar() : _contar(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motor?.cancel();
    _ocultarAviso?.cancel();
    _ocultarLlegada?.cancel();
    _estado.removeListener(_mirarRivales);
    _soltarAviso();
    _cuenta?.dispose();
    _llegada.dispose();
    super.dispose();
  }

  // --- Sala en línea ---------------------------------------------------------

  String? _proximaClave() =>
      _enLinea ? _estado.sala?.siguienteClave(_nivel, _estado.yo.id) : null;

  Set<String> _terminaron() => {...?_estado.sala?.resultados[_clave]?.keys};

  /// La pantalla nueva puede haberlo tomado antes de cerrarse esta.
  void _soltarAviso() {
    if (_estado.avisoEnPartida == _avisarArriba) _estado.avisoEnPartida = null;
  }

  /// Cada segundo de la cuenta: número, tictac y vibración.
  void _contar() {
    final cuenta = _cuenta;
    if (cuenta == null || !mounted) return;
    final n = cuenta.value;
    if (n > 0) {
      setState(() {});
      _estado.guia.vibrar(1);
      if (n > 3) {
        // De una vez, para que un número no corte la voz del anterior.
        _estado.guia.decir('${_partida.refugio.nombre}. ¡Prepárate! 3, 2, 1.');
      } else {
        _estado.guia.tocar(Efecto.paso);
      }
      return;
    }
    setState(() => _cuenta = null);
    cuenta.removeListener(_contar);
    // Está avisando ahora mismo: se libera al terminar.
    scheduleMicrotask(cuenta.dispose);
    _estado.guia.tocar(Efecto.poder);
    _estado.guia.vibrar(3);
    _arrancar();
    // Con la app fuera de la vista, la partida espera en pausa.
    final vida = WidgetsBinding.instance.lifecycleState;
    if (vida == AppLifecycleState.paused || vida == AppLifecycleState.hidden) {
      _pausar();
    }
  }

  void _arrancar() {
    _enPausa = false;
    if (_estado.modo.describePosicion) {
      _dondeEstoy();
    } else {
      _estado.guia.decir('¡A buscar!');
    }
  }

  /// Avisa cuando otro termina la misma carrera antes que yo. Sale del
  /// resultado que ya se sube: no cuesta más escrituras.
  void _mirarRivales() {
    if (!mounted || _estado.avisoEnPartida != _avisarArriba) return;
    final antes = _llegaron;
    _llegaron = _terminaron();
    final resultados = _estado.sala?.resultados[_clave];
    final nuevos = [
      for (final id in _llegaron)
        if (id != _estado.yo.id && !antes.contains(id)) resultados![id]!,
    ];
    if (nuevos.isEmpty) return;
    final nombres = nuevos.map((r) => r.jugador.nombre).join(' y ');
    final varios = nuevos.length > 1;
    // Quien se rindió terminó, pero no cruzó la puerta.
    final cruzo = nuevos.every((r) => r.marca != null);
    _avisarArriba(
      '¡$nombres ya ${cruzo ? 'cruz' : 'termin'}${varios ? 'aron' : 'ó'}, '
      'te ${varios ? 'están' : 'está'} esperando!',
    );
  }

  /// Mensaje arriba, sobre el título: no tapa el tablero ni los controles.
  void _avisarArriba(String texto) {
    _estado.guia.tocar(Efecto.objeto);
    _estado.guia.vibrar(2);
    _estado.guia.decir(texto);
    _llegada.value = texto;
    _ocultarLlegada?.cancel();
    _ocultarLlegada = Timer(
      const Duration(seconds: 4),
      () => _llegada.value = null,
    );
  }

  Widget _cartelLlegada(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final apaisado = esApaisado(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SafeArea(
          child: Align(
            // Acostado no hay título: va sobre la columna de la cruceta.
            alignment: apaisado ? Alignment.topLeft : Alignment.topCenter,
            child: Container(
              width: apaisado ? 192 : null,
              constraints: const BoxConstraints(maxWidth: 420),
              margin: EdgeInsets.symmetric(
                horizontal: apaisado ? 2 : 10,
                vertical: 4,
              ),
              child: ValueListenableBuilder(
                valueListenable: _llegada,
                builder: (context, texto, _) => texto == null
                    ? const SizedBox()
                    : Material(
                        color: colores.primary,
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.flag, color: colores.onPrimary),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  texto,
                                  maxLines: apaisado ? 3 : 2,
                                  overflow: TextOverflow.ellipsis,
                                  textScaler: MediaQuery.textScalerOf(context)
                                      .clamp(maxScaleFactor: 1.2),
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    color: colores.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Si la app pasa a segundo plano, el juego se detiene solo.
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado != AppLifecycleState.resumed) _pausar();
  }

  void _latido() {
    if (_enPausa || !mounted) return;
    final inminente = _partida.peligroInminente;
    final sucesos = _partida.avanzar(_pulso);
    if (sucesos.isEmpty && inminente == _partida.peligroInminente) {
      // Solo se movió el animal: basta con el lienzo, sin reconstruir nada.
      _escena.currentState?.sincronizar();
      return;
    }
    setState(() {});
    _comunicar(sucesos);
  }

  void _jugada(List<Suceso> Function() accion) {
    if (_enPausa) return;
    late List<Suceso> sucesos;
    setState(() => sucesos = accion());
    _comunicar(sucesos);
  }

  /// Lleva cada suceso a todos los canales: efecto, sonido, vibración, voz y
  /// texto.
  void _comunicar(List<Suceso> sucesos) {
    if (sucesos.isEmpty) return;
    var vibracion = 0;
    for (final s in sucesos) {
      _escena.currentState?.mostrar(s);
      final (efecto, pulsos) = switch (s.evento) {
        Evento.paso => (Efecto.paso, _partida.calor.intensidad),
        Evento.bloqueo || Evento.informe => (null, 1),
        Evento.tesoro => (Efecto.tesoro, 4),
        Evento.objeto => (Efecto.objeto, 2),
        Evento.moneda => (Efecto.moneda, 2),
        Evento.poder || Evento.onda || Evento.escudo => (Efecto.poder, 2),
        Evento.mareo => (Efecto.mareo, 3),
        Evento.superEfectivo => (Efecto.tesoro, 4),
        Evento.inmune => (Efecto.golpe, 1),
        Evento.rastroPerdido => (null, 1),
        Evento.alerta || Evento.avisoPared => (Efecto.alerta, 2),
        Evento.avancePared => (null, 2),
        Evento.golpe || Evento.perdio => (Efecto.golpe, 2),
        Evento.gano => (Efecto.victoria, 5),
      };
      if (s.evento == Evento.moneda) {
        _estado.sumarMonedas(1);
        _monedasTurno++;
      }
      if (efecto != null) _estado.guia.tocar(efecto);
      vibracion = max(vibracion, pulsos);
    }
    _estado.guia.vibrar(vibracion);

    if (_partida.ganada) {
      _turno == null ? _celebrar() : _terminarTurno();
    } else if (_partida.perdida) {
      _reintentar(sucesos.last.texto);
    } else {
      final texto = sucesos.map((s) => s.texto).join(' ');
      final soloPaso = sucesos.every((s) => s.evento == Evento.paso);
      _estado.guia.decir(
        soloPaso && _estado.modo.describePosicion
            ? '$texto ${_partida.textoPosicion}'
            : texto,
      );
      if (!soloPaso) _mostrarAviso(texto);
    }
  }

  /// Sin barra de subtítulos, los avisos salen un momento sobre el tablero.
  void _mostrarAviso(String texto) {
    if (_estado.modo.subtitulos) return;
    setState(() => _aviso = texto);
    _ocultarAviso?.cancel();
    _ocultarAviso = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _aviso = null);
    });
  }

  void _mover(Direccion d) {
    final antes = _partida.posicion;
    _jugada(() => _partida.mover(d));
    if (_partida.escondido && _partida.posicion != antes) {
      _estado.guia.tocar(Efecto.hojas);
    }
  }

  void _especial() => _jugada(_partida.usarEspecial);

  void _saludarGavilan() {
    final frase = frasesGavilan[_fraseGavilan++ % frasesGavilan.length];
    _estado.guia.tocar(Efecto.gavilan);
    _estado.guia.vibrar(1);
    _estado.guia.decir('El Gavilán Gris dice: $frase');
    _mostrarAviso(frase);
  }

  void _habilidad() => _jugada(_partida.usarHabilidad);
  void _atacar() => _jugada(_partida.atacar);
  void _usar(Objeto o) => _jugada(() => _partida.usarObjeto(o));
  void _dondeEstoy() => _estado.guia.decir(_partida.describir());

  void _alternarVision() {
    setState(() => _visionAnimal = !_visionAnimal);
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      _visionAnimal ? 'Visión animal activada.' : 'Visión animal desactivada.',
    );
  }

  // --- Diálogos: el tiempo se detiene mientras hay uno abierto -------------

  Future<T?> _dialogo<T>({
    required String titulo,
    required List<Widget> contenido,
    required List<Widget> Function(BuildContext) acciones,
  }) {
    _enPausa = true;
    return showDialog<T>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          scrollable: true,
          actionsOverflowButtonSpacing: 10,
          title: Text(titulo, textAlign: TextAlign.center),
          insetPadding: esMovil(context)
              ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
              : null,
          titlePadding: esApaisado(context)
              ? const EdgeInsets.fromLTRB(20, 12, 20, 0)
              : null,
          contentPadding: esMovil(context)
              ? const EdgeInsets.fromLTRB(18, 12, 18, 12)
              : null,
          actionsPadding: esMovil(context)
              ? const EdgeInsets.fromLTRB(16, 4, 16, 14)
              : null,
          content: Column(mainAxisSize: MainAxisSize.min, children: contenido),
          actions: _ordenar(context, acciones(context)),
        ),
      ),
    );
  }

  /// En móvil los botones ocupan todo el ancho: apilados, o en fila si el
  /// teléfono está acostado.
  List<Widget> _ordenar(BuildContext context, List<Widget> botones) {
    if (!esMovil(context)) return botones;
    if (esApaisado(context)) {
      return [
        Row(
          children: [
            for (final (i, b) in botones.indexed) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: b),
            ],
          ],
        ),
      ];
    }
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, b) in botones.indexed) ...[
            if (i > 0) const SizedBox(height: 10),
            b,
          ],
        ],
      ),
    ];
  }

  Widget _dice(String sprite, String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        SpriteVivo(sprite, lado: 60),
        const SizedBox(width: 12),
        Expanded(child: Text(texto, style: const TextStyle(fontSize: 16))),
      ],
    ),
  );

  Future<void> _presentar() async {
    if (!mounted) return;
    final zona = _partida.zona;
    final animal = zona.animal;
    final cuidado =
        '${animal.nombreInicial} ${animal.motivo}. Solo protege su '
        'hogar: esquiva su mirada o usa tu maná.';
    const meta =
        'Busca 3 huevos o pollitos y sal por la puerta. Con uno ya se abre.';
    final ventaja = _partida.ventaja;
    final turno = _turno;
    final turnos = turno == null
        ? null
        : _enLinea
        ? 'Estás en la sala. Al terminar verás el podio con tus amigos.'
        : 'Empieza ${turno.nombre}. Jugarán ${_ronda.length} por turnos y al '
              'final sale el podio.';
    _estado.guia.decir(
      '${_partida.refugio.nombre}. ${zona.historia} $cuidado $meta '
      '${turnos ?? ''}',
    );
    await _dialogo<void>(
      titulo: _partida.refugio.nombre,
      contenido: [
        _dice(Sprites.gavilan, zona.historia),
        _dice(animal.sprite, cuidado),
        _dice(Sprites.pollito, meta),
        if (turnos != null) _dice(turno!.heroe.sprite, turnos),
        if (_partida.reglas.pared)
          Text(
            '${zona.region.peligro} avanzará desde abajo. ¡No te demores!',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        if (ventaja != null)
          ListTile(
            leading: Icon(ventaja.icono),
            title: Text('Premio activo: ${ventaja.texto}'),
          ),
      ],
      acciones: (context) => [
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PantallaGuia(animal: animal),
            ),
          ),
          icon: const Icon(Icons.menu_book),
          label: const Text('Guía'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('¡Empezar!'),
        ),
      ],
    );
    if (mounted) _arrancar();
  }

  Future<void> _pausar() async {
    if (_enPausa || !mounted) return;
    _estado.guia.decir('Pausa.');
    final opcion = await _dialogo<String>(
      titulo: 'Pausa',
      contenido: [
        for (final o in Objeto.values)
          _dice(o.sprite, '${o.nombre}. ${o.poder}: ${o.efecto}.'),
        const Text('Atacar gasta 2 de maná. Cada huevo o pollito da 2.'),
      ],
      acciones: (context) => [
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, 'seguir'),
          child: const Text('Continuar'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, 'repetir'),
          child: const Text('Reiniciar'),
        ),
        ?_botonRendirse(context),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, 'mapa'),
          child: const Text('Ir al mapa'),
        ),
      ],
    );
    _resolver(opcion);
  }

  Future<void> _reintentar(String causa) async {
    _estado.guia.decir('$causa ¡Inténtalo otra vez!');
    _resolver(
      await _dialogo<String>(
        titulo: '¡Casi!',
        contenido: [_dice(_partida.heroe.sprite, causa)],
        acciones: (context) => [
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, 'repetir'),
            child: const Text('Intentar otra vez'),
          ),
          ?_botonRendirse(context),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, 'mapa'),
            child: const Text('Ir al mapa'),
          ),
        ],
      ),
    );
  }

  Widget? _botonRendirse(BuildContext context) => _turno == null
      ? null
      : OutlinedButton(
          onPressed: () => Navigator.pop(context, 'rendirse'),
          child: const Text('Terminar mi turno'),
        );

  /// Anota el turno que acaba y pasa el teléfono, o muestra el podio.
  Future<void> _terminarTurno() async {
    _enPausa = true;
    final p = _partida;
    final jugador = _turno!;
    final marca = p.ganada ? Marca(tiempo: p.tiempo, puntos: p.puntos) : null;
    if (marca != null) {
      await _estado.guardarTurno(
        _nivel,
        p.estrellas,
        p.inventario,
        p.especial,
        p.especiales,
      );
      await _estado.anotarMarca(_nivel, marca, de: jugador.nombre);
    }
    _resultados.add(
      Resultado(
        jugador: jugador,
        marca: marca,
        tesoros: p.estrellas,
        objetos: p.objetosRecogidos,
        monedas: _monedasTurno,
      ),
    );
    if (!mounted) return;
    if (_indice == _ronda.length - 1) return _mostrarPodio();

    final sigue = _ronda[_indice + 1];
    final resumen = marca == null
        ? '${jugador.nombre} no terminó esta vez.'
        : '${jugador.nombre}: ${marca.puntos} puntos en ${marca.reloj}.';
    final pasa = 'Pasa el teléfono a ${sigue.nombre}.';
    _estado.guia.decir(
      marca == null
          ? '$resumen $pasa'
          : '¡Bien hecho, ${jugador.nombre}! ${marca.hablada}. $pasa',
    );
    await _dialogo<void>(
      titulo: 'Turno de ${sigue.nombre}',
      contenido: [
        Text(
          resumen,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17),
        ),
        const SizedBox(height: 40), // Lugar para los gorros.
        HeroeVestido(sigue.heroe, lado: 96),
        const SizedBox(height: 12),
        Text(
          pasa,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ],
      acciones: (context) => [
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context),
          child: Text('Soy ${sigue.nombre}, ¡empezar!'),
        ),
      ],
    );
    if (!mounted) return;
    setState(() {
      _indice++;
      _reiniciarTurno();
    });
    _enPausa = false;
    _estado.guia.decir('¡A buscar, ${sigue.nombre}!');
  }

  void _reiniciarTurno() {
    _monedasTurno = 0;
    _partida = _nuevaPartida();
    _visionAnimal = false;
    _aviso = null;
  }

  Future<void> _mostrarPodio() async {
    final puestos = clasificar(_resultados);
    String? clave;
    if (_enLinea) {
      // El premio llega solo cuando terminan todos.
      clave = _estado.publicarResultado(
        _nivel,
        _resultados.single,
        carrera: _clave,
      );
      _soltarAviso();
      _llegada.value = null;
    } else {
      // Se guarda antes de mostrarlo: cerrar la app no pierde el premio.
      final bonos = puestos.fold(0, (a, p) => a + p.bono);
      if (bonos > 0) await _estado.sumarMonedas(bonos);
      if (!mounted) return;
    }
    final alguien = puestos.first.termino;
    final esUltimo = _nivel == totalNiveles - 1;
    if (alguien) _estado.guia.tocar(Efecto.victoria);
    final opcion = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        builder: (_) => PantallaPodio(
          refugio: _partida.refugio.nombre,
          puestos: puestos,
          clave: clave,
          haySiguiente:
              alguien && !esUltimo && _estado.progreso.abierto(_nivel + 1),
          logros: _estado.recogerLogros(),
        ),
      ),
    );
    // Otra partida de la sala pudo abrirse encima y cerrar el podio.
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
    if (alguien && esUltimo) {
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const PantallaComic()));
    }
    _resolver(opcion);
  }

  Future<void> _celebrar() async {
    final estrellas = _partida.estrellas;
    final perfecto = estrellas == Partida.totalTesoros;
    final esUltimo = _nivel == totalNiveles - 1;
    final disculpa = _partida.refugio.disculpa;
    final marca = Marca(tiempo: _partida.tiempo, puntos: _partida.puntos);
    await _estado.guardarResultado(_nivel, estrellas, _partida.inventario, {
      _partida.especial: _partida.especiales,
    });
    final logros = _estado.recogerLogros();
    final mejora = await _estado.anotarMarca(_nivel, marca);
    final mejor = _estado.records.de(_estado.perfil, _nivel)!;
    if (!mounted) return;
    if (esUltimo) {
      _enPausa = true;
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const PantallaComic()));
      if (!mounted) return;
    }
    _estado.guia.decir(
      '¡Refugio completado! $estrellas de 3 estrellas, ${marca.hablada}. '
      '${mejora.hay ? '¡Nuevo récord! ' : ''}'
      '${logros.map((l) => 'Logro: ${l.nombre}. ').join()}El Gavilán Gris dice: '
      '$disculpa ${perfecto && !esUltimo ? 'Elige un premio.' : ''}',
    );
    _resolver(
      await _dialogo<String>(
        titulo: esUltimo ? '¡Completaste la aventura!' : '¡Refugio completado!',
        contenido: [
          Estrellas(estrellas, lado: 52),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < estrellas; i++)
                SpriteVivo(
                  i.isEven ? Sprites.pollito : Sprites.huevo,
                  lado: 56,
                  fase: i * .3,
                ),
            ],
          ),
          const SizedBox(height: 8),
          _Resultado(marca: marca, mejor: mejor, mejora: mejora),
          const SizedBox(height: 8),
          _Monedas(
            halladas: _partida.monedasHalladas,
            total: _estado.progreso.monedas,
            logros: logros,
          ),
          const SizedBox(height: 12),
          _dice(Sprites.gavilan, '«$disculpa»'),
          if (perfecto && !esUltimo) ...[
            const Text(
              '¡3 de 3! Elige un premio y sigue:',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            for (final v in Ventaja.values)
              if (v != Ventaja.tiempo || _estado.pared)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Builder(
                    builder: (context) => SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context, v.name),
                        icon: Icon(v.icono),
                        label: Text(v.texto),
                      ),
                    ),
                  ),
                ),
          ],
        ],
        acciones: (context) => [
          if (!perfecto && !esUltimo)
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.pop(context, 'siguiente'),
              child: const Text('Siguiente refugio'),
            ),
          if (!perfecto)
            OutlinedButton(
              onPressed: () => Navigator.pop(context, 'repetir'),
              child: const Text('Buscar las 3'),
            ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, 'mapa'),
            child: const Text('Ir al mapa'),
          ),
        ],
      ),
    );
  }

  void _resolver(String? opcion) {
    if (!mounted) return;
    if (opcion == 'seguir') {
      _enPausa = false;
      return;
    }
    if (opcion == 'mapa' || opcion == null) {
      Navigator.pop(context);
      return;
    }
    if (opcion == 'rendirse') {
      _terminarTurno();
      return;
    }
    final premio = Ventaja.values.asNameMap()[opcion];
    if (premio != null) _estado.elegirVentaja(premio);
    setState(() {
      if (opcion == 'repetir') {
        // Las monedas ya encontradas en el turno se conservan.
        final monedas = _monedasTurno;
        _reiniciarTurno();
        _monedasTurno = monedas;
        return;
      }
      if (opcion != 'otra') _nivel++;
      _indice = 0;
      _resultados.clear();
      if (_enLinea) {
        _clave = _proximaClave();
        _llegaron = _terminaron();
        _estado.avisoEnPartida = _avisarArriba;
      }
      _reiniciarTurno();
    });
    if (opcion == 'repetir') {
      _enPausa = false;
      _estado.guia.decir(_partida.refugio.nombre);
    } else {
      _presentar();
    }
  }

  // --- Interfaz -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final modo = _estado.modo;
    final movil = esMovil(context);
    final apaisado = esApaisado(context);
    VoidCallback paso(Direccion d) =>
        () => _mover(d);
    return CallbackShortcuts(
      // Teclado en Chrome.
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): paso(
          Direccion.arriba,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowDown): paso(
          Direccion.abajo,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): paso(
          Direccion.izquierda,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowRight): paso(
          Direccion.derecha,
        ),
        const SingleActivator(LogicalKeyboardKey.keyH): _habilidad,
        const SingleActivator(LogicalKeyboardKey.keyA): _atacar,
        const SingleActivator(LogicalKeyboardKey.keyD): _dondeEstoy,
        const SingleActivator(LogicalKeyboardKey.keyP): _pausar,
        const SingleActivator(LogicalKeyboardKey.digit1): () =>
            _usar(Objeto.pescado),
        const SingleActivator(LogicalKeyboardKey.digit2): () =>
            _usar(Objeto.aji),
        const SingleActivator(LogicalKeyboardKey.digit3): () =>
            _usar(Objeto.mora),
        const SingleActivator(LogicalKeyboardKey.digit4): _especial,
      },
      child: Focus(
        autofocus: true,
        child: _conAvisos(
          PantallaBase(
            titulo: _titulo,
            anchoMaximo: apaisado ? double.infinity : 960,
            sinBarra: apaisado,
            subtitulosFijos: true,
            acciones: [_botonPausa()],
            child: LayoutBuilder(
              builder: (context, espacio) {
                if (apaisado) return _apaisado(espacio);
                final cruceta = !movil
                    ? 58.0
                    : espacio.maxWidth < 350
                    ? 50.0
                    : espacio.maxWidth >= 400 && espacio.maxHeight >= 700
                    ? 64.0
                    : 58.0;
                // En teléfonos bajos el tablero importa más que el paisaje.
                final conPaisaje = !movil || espacio.maxHeight >= 600;
                final ancho = espacio.maxWidth >= 720;
                // En vertical el paisaje va encima del tablero.
                final proporcion =
                    _partida.columnas /
                    (_partida.filas +
                        (ancho || !conPaisaje ? 0 : _altoPaisaje));
                // Lo que ocupan marcador y controles en vertical.
                final resto =
                    (movil ? 284.0 + (cruceta - 58) * 3 : 268.0) +
                    (modo.describePosicion ? 60 : 0) +
                    (_puedeVerDeNoche ? 52 : 0);
                final anchoTablero = ancho
                    ? min(
                        (espacio.maxHeight - 12) * proporcion,
                        espacio.maxWidth - 400,
                      )
                    : min(
                        espacio.maxWidth - 8,
                        (espacio.maxHeight - resto) * proporcion,
                      );
                final lado = max(movil ? 156.0 : 230.0, anchoTablero);
                final tablero = SizedBox(width: lado, child: _tablero());
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: ancho
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              tablero,
                              const SizedBox(width: 24),
                              SizedBox(
                                width: 350,
                                child: Column(
                                  children: [
                                    _paisaje(350, 120),
                                    const SizedBox(height: 14),
                                    _marcador(),
                                    const SizedBox(height: 14),
                                    _controles(58),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _marcador(),
                              const SizedBox(height: 2),
                              if (conPaisaje)
                                _paisaje(
                                  lado,
                                  max(
                                    movil ? 48 : 0,
                                    lado / _partida.columnas * _altoPaisaje,
                                  ),
                                ),
                              tablero,
                              const SizedBox(height: 8),
                              _controles(cruceta),
                            ],
                          ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// En una sala en línea, encima van la cuenta atrás y los avisos.
  Widget _conAvisos(Widget pantalla) => !_enLinea
      ? pantalla
      : Stack(
          fit: StackFit.expand,
          children: [
            pantalla,
            Builder(builder: _cartelLlegada),
            if (_cuenta case final cuenta?)
              PanelCuenta(
                numero: cuenta.value,
                refugio: _partida.refugio.nombre,
                jugadores: (_estado.sala?.jugadores ?? const [])
                    .map((j) => j.nombre)
                    .join(' · '),
                heroe: _partida.heroe,
              ),
          ],
        );

  String get _titulo => _turno == null || _enLinea
      ? _partida.refugio.nombre
      : 'Turno de ${_turno!.nombre}';

  Widget _botonPausa() => IconButton(
    tooltip: 'Pausa',
    onPressed: _pausar,
    icon: const Icon(Icons.pause),
  );

  /// Teléfono acostado: cruceta para el pulgar izquierdo, tablero al centro
  /// usando todo el alto y acciones para el derecho.
  Widget _apaisado(BoxConstraints espacio) {
    const izquierda = 192.0;
    final tablero = min(
      (espacio.maxHeight - 8) * _partida.columnas / _partida.filas,
      espacio.maxWidth - izquierda - 180 - 24,
    );
    final derecha = min(320.0, espacio.maxWidth - izquierda - tablero - 24);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        SizedBox(
          width: izquierda,
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Row(
                    children: [
                      const BackButton(),
                      _botonPausa(),
                      ...PantallaBase.botonesGuia(_estado.guia),
                    ],
                  ),
                  Text(
                    _titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _Flechas(onDireccion: _mover),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: tablero, child: _tablero()),
        SizedBox(
          width: derecha,
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _marcador(),
                  const SizedBox(height: 4),
                  _acciones(),
                  ..._extras(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Alto del paisaje en casillas, en pantallas verticales.
  static const _altoPaisaje = .9;

  /// Vista de la región, con el Gavilán Gris curioseando.
  Widget _paisaje(double ancho, double alto) => SizedBox(
    width: ancho,
    height: alto,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Paisaje(
            _partida.zona.region,
            cueva: _partida.refugio.esCueva,
            contraste: _estado.modo.altoContraste,
          ),
        ),
        Align(
          alignment: const Alignment(.92, 1),
          child: Tocable(
            etiqueta: 'Saludar al Gavilán Gris',
            onTap: _saludarGavilan,
            child: SpriteVivo(Sprites.gavilan, lado: min(alto, 72)),
          ),
        ),
      ],
    ),
  );

  Widget _tablero() {
    final aviso = _aviso;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Escena(
          key: _escena,
          partida: _partida,
          contraste: _estado.modo.altoContraste,
          visionAnimal: _visionAnimal,
          ondas: _estado.modo.ondas,
          onDireccion: _mover,
          ropa: _estado.progreso.ropaDe(_partida.heroe),
        ),
        if (aviso != null)
          IgnorePointer(
            child: ExcludeSemantics(
              child: Container(
                margin: const EdgeInsets.all(8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xE610142B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  aviso,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _marcador() {
    final colores = Theme.of(context).colorScheme;
    final p = _partida;
    final icono = esMovil(context) && MediaQuery.sizeOf(context).width >= 350
        ? 24.0
        : 20.0;
    Widget fila(
      String etiqueta,
      int llenos,
      int total,
      IconData lleno,
      IconData vacio,
      Color color,
    ) => Semantics(
      label: '$etiqueta: $llenos de $total',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < total; i++)
              Icon(i < llenos ? lleno : vacio, size: icono, color: color),
          ],
        ),
      ),
    );
    return Column(
      children: [
        // Con cinco corazones o letra grande pasa a otra línea.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            children: [
              Estrellas(p.estrellas, lado: icono + 2),
              fila(
                'Energía',
                p.energia,
                p.energiaMaxima,
                Icons.favorite,
                Icons.favorite_border,
                colores.error,
              ),
              fila(
                'Maná',
                p.mana,
                Partida.manaMaximo,
                Icons.water_drop,
                Icons.water_drop_outlined,
                colores.secondary,
              ),
            ],
          ),
        ),
        MedidorCalor(p.calor),
      ],
    );
  }

  static final _compacto = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),
    textStyle: const WidgetStatePropertyAll(
      TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );

  /// En móvil un texto que no cabe se encoge en vez de partirse.
  Widget _ajustar(Widget texto) =>
      esMovil(context) ? FittedBox(fit: BoxFit.scaleDown, child: texto) : texto;

  Widget _controles(double cruceta) => Column(
    children: [
      Row(
        children: [
          _Flechas(onDireccion: _mover, lado: cruceta),
          const SizedBox(width: 10),
          Expanded(child: _acciones()),
        ],
      ),
      ..._extras(),
    ],
  );

  /// Habilidad, ataque y objetos.
  Widget _acciones() {
    final p = _partida;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          style: _compacto,
          onPressed: _habilidad,
          child: Text(
            '${p.heroe.habilidad} (${p.usos})',
            semanticsLabel:
                '${p.heroe.habilidad}. ${p.heroe.efecto}. Quedan '
                '${p.usos} usos',
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 6),
        // Sigue activo sin maná: al tocarlo explica qué falta.
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: _compacto,
                onPressed: _atacar,
                icon: Icon(
                  p.mana >= Partida.costoAtaque
                      ? Icons.flash_on
                      : Icons.flash_off,
                ),
                label: _ajustar(
                  Text(
                    'Atacar',
                    semanticsLabel:
                        'Atacar para marear a ${p.zona.animal.nombre}. '
                        'Cuesta 2 de maná, tienes ${p.mana}',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 58,
              child: _BotonObjeto(
                sprite: p.especial.sprite,
                nombre: p.especial.nombre,
                efecto: '${p.especial.poder}: ${p.especial.efecto}',
                cantidad: p.especiales,
                onTap: _especial,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final o in Objeto.values)
              Expanded(
                child: _BotonObjeto(
                  sprite: o.sprite,
                  nombre: o.nombre,
                  efecto: '${o.poder}: ${o.efecto}',
                  cantidad: p.inventario[o] ?? 0,
                  onTap: () => _usar(o),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Botones que solo salen en algunos modos o cuevas.
  List<Widget> _extras() => [
    if (_estado.modo.describePosicion)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: _compacto,
            onPressed: _dondeEstoy,
            child: const Text('¿Dónde estoy?'),
          ),
        ),
      ),
    if (_puedeVerDeNoche && esApaisado(context))
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: SizedBox(
          width: double.infinity,
          child: Semantics(
            toggled: _visionAnimal,
            child: OutlinedButton.icon(
              style: _compacto,
              onPressed: _alternarVision,
              icon: Icon(
                _visionAnimal ? Icons.visibility : Icons.visibility_off,
              ),
              label: _ajustar(
                Text('Visión animal: ${_visionAnimal ? 'sí' : 'no'}'),
              ),
            ),
          ),
        ),
      )
    else if (_puedeVerDeNoche)
      SwitchListTile(
        dense: true,
        title: const Text('Visión animal', style: TextStyle(fontSize: 16)),
        secondary: const Icon(Icons.visibility),
        value: _visionAnimal,
        onChanged: (_) => _alternarVision(),
      ),
  ];
}

/// Tiempo y puntos de la partida, con aviso si se superó la marca.
class _Resultado extends StatelessWidget {
  const _Resultado({
    required this.marca,
    required this.mejor,
    required this.mejora,
  });

  final Marca marca;
  final Marca mejor;
  final Mejora mejora;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    Widget dato(IconData icono, String valor, String record) => Expanded(
      child: Column(
        children: [
          Icon(icono, color: colores.primary),
          Text(
            valor,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          Text(record, textAlign: TextAlign.center),
        ],
      ),
    );
    return Column(
      children: [
        if (mejora.hay)
          Vivo(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: colores.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events, color: colores.onPrimary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '¡Nuevo récord!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: colores.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            dato(Icons.timer, marca.reloj, 'Mejor: ${mejor.reloj}'),
            dato(
              Icons.military_tech,
              '${marca.puntos} pts',
              'Mejor: ${mejor.puntos}',
            ),
          ],
        ),
      ],
    );
  }
}

/// Moneditas de la partida y logros recién ganados.
class _Monedas extends StatelessWidget {
  const _Monedas({
    required this.halladas,
    required this.total,
    required this.logros,
  });

  final int halladas;
  final int total;
  final List<Logro> logros;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const PixelSprite(spriteMoneda, lado: 28),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Monedas: +$halladas (tienes $total)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      for (final l in logros)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.workspace_premium),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Logro: ${l.nombre} (+${l.premio} monedas)',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// Objeto guardado con su cantidad. Con cero se ve apagado y no responde.
class _BotonObjeto extends StatelessWidget {
  const _BotonObjeto({
    required this.sprite,
    required this.nombre,
    required this.efecto,
    required this.cantidad,
    required this.onTap,
  });

  final String sprite;
  final String nombre;
  final String efecto;
  final int cantidad;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final hay = cantidad > 0;
    return Semantics(
      button: true,
      enabled: hay,
      label: '$nombre, tienes $cantidad. $efecto',
      onTap: hay ? onTap : null,
      excludeSemantics: true,
      child: Tooltip(
        message: efecto,
        excludeFromSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: hay ? onTap : null,
          child: Container(
            height: 56,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: hay ? colores.surfaceContainer : null,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hay ? colores.primary : colores.outline,
                width: hay ? 2.5 : 1,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: hay ? 1 : .35,
                  child: PixelSprite(sprite, lado: 36),
                ),
                Positioned(
                  right: 4,
                  bottom: 0,
                  child: Text(
                    '$cantidad',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: colores.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cruceta con botones de 58 px, o según el teléfono.
class _Flechas extends StatelessWidget {
  const _Flechas({required this.onDireccion, this.lado = 58});

  final double lado;
  final ValueChanged<Direccion> onDireccion;

  Widget _boton(Direccion d, IconData icono, String nombre) => SizedBox.square(
    dimension: lado,
    child: IconButton.filled(
      iconSize: 34,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      tooltip: nombre,
      onPressed: () => onDireccion(d),
      icon: Icon(icono),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _boton(Direccion.arriba, Icons.arrow_upward, 'Arriba'),
      Row(
        children: [
          _boton(Direccion.izquierda, Icons.arrow_back, 'Izquierda'),
          SizedBox(width: lado),
          _boton(Direccion.derecha, Icons.arrow_forward, 'Derecha'),
        ],
      ),
      _boton(Direccion.abajo, Icons.arrow_downward, 'Abajo'),
    ],
  );
}
