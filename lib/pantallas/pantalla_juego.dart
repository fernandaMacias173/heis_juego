import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../estado/records.dart';
import '../juego/catalogo.dart';
import '../juego/partida.dart';
import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../servicios/sonido.dart';
import '../widgets/escena.dart';
import '../widgets/estrellas.dart';
import '../widgets/formas_calor.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/vivo.dart';
import 'pantalla_guia.dart';

/// Un refugio en juego. Es la misma pantalla para los 27: todo lo que cambia
/// viene del catálogo.
class PantallaJuego extends StatefulWidget {
  const PantallaJuego({super.key, required this.nivel, this.azar});

  final int nivel;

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

  Partida _nuevaPartida() => Partida(
    zona: zonaDe(_nivel),
    refugio: refugioDe(_nivel),
    heroe: _estado.heroe,
    reglas: Reglas.para(_estado.modo, pared: _estado.pared),
    ventaja: _estado.progreso.ventaja,
    inventario: _estado.progreso.inventario,
    azar: widget.azar,
  );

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _presentar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motor?.cancel();
    _ocultarAviso?.cancel();
    super.dispose();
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
      if (efecto != null) _estado.guia.tocar(efecto);
      vibracion = max(vibracion, pulsos);
    }
    _estado.guia.vibrar(vibracion);

    if (_partida.ganada) {
      _celebrar();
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

  void _mover(Direccion d) => _jugada(() => _partida.mover(d));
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
          content: Column(mainAxisSize: MainAxisSize.min, children: contenido),
          actions: acciones(context),
        ),
      ),
    );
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
    _estado.guia.decir(
      '${_partida.refugio.nombre}. ${zona.historia} $cuidado $meta',
    );
    await _dialogo<void>(
      titulo: _partida.refugio.nombre,
      contenido: [
        _dice(Sprites.gavilan, zona.historia),
        _dice(animal.sprite, cuidado),
        _dice(Sprites.pollito, meta),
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
    if (!mounted) return;
    _enPausa = false;
    if (_estado.modo.describePosicion) {
      _dondeEstoy();
    } else {
      _estado.guia.decir('¡A buscar!');
    }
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
          OutlinedButton(
            onPressed: () => Navigator.pop(context, 'mapa'),
            child: const Text('Ir al mapa'),
          ),
        ],
      ),
    );
  }

  Future<void> _celebrar() async {
    final estrellas = _partida.estrellas;
    final perfecto = estrellas == Partida.totalTesoros;
    final esUltimo = _nivel == totalNiveles - 1;
    final disculpa = _partida.refugio.disculpa;
    final marca = Marca(tiempo: _partida.tiempo, puntos: _partida.puntos);
    await _estado.guardarResultado(_nivel, estrellas, _partida.inventario);
    final mejora = await _estado.anotarMarca(_nivel, marca);
    final mejor = _estado.records.de(_estado.nombre, _nivel)!;
    if (!mounted) return;
    _estado.guia.decir(
      '¡Refugio completado! $estrellas de 3 estrellas, ${marca.hablada}. '
      '${mejora.hay ? '¡Nuevo récord! ' : ''}El Gavilán Gris dice: '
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
          const SizedBox(height: 12),
          _dice(Sprites.gavilan, '«$disculpa»'),
          if (esUltimo)
            _dice(
              Heroe.gallina.sprite,
              'Mamá Valiente lo abrazó: «Claro que sí. Pero la próxima vez, '
              'pregunta primero».',
            ),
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
    final premio = Ventaja.values.asNameMap()[opcion];
    if (premio != null) _estado.elegirVentaja(premio);
    setState(() {
      if (opcion != 'repetir') _nivel++;
      _partida = _nuevaPartida();
      _visionAnimal = false;
      _aviso = null;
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
      },
      child: Focus(
        autofocus: true,
        child: PantallaBase(
          titulo: _partida.refugio.nombre,
          anchoMaximo: 960,
          subtitulosFijos: true,
          acciones: [
            IconButton(
              tooltip: 'Pausa',
              onPressed: _pausar,
              icon: const Icon(Icons.pause),
            ),
          ],
          child: LayoutBuilder(
            builder: (context, espacio) {
              final ancho = espacio.maxWidth >= 720;
              final proporcion = _partida.columnas / _partida.filas;
              // Lo que ocupan marcador y controles en vertical.
              final resto =
                  306.0 +
                  (modo.describePosicion ? 60 : 0) +
                  (_puedeVerDeNoche ? 52 : 0);
              final anchoTablero = ancho
                  ? min(
                      (espacio.maxHeight - 24) * proporcion,
                      espacio.maxWidth - 400,
                    )
                  : min(
                      espacio.maxWidth - 20,
                      (espacio.maxHeight - resto) * proporcion,
                    );
              final tablero = SizedBox(
                width: max(230, anchoTablero),
                child: _tablero(),
              );
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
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
                                  _marcador(),
                                  const SizedBox(height: 16),
                                  _controles(),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _marcador(),
                            const SizedBox(height: 4),
                            tablero,
                            const SizedBox(height: 8),
                            _controles(),
                          ],
                        ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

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
              Icon(i < llenos ? lleno : vacio, size: 20, color: color),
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
              Estrellas(p.estrellas),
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

  Widget _controles() {
    final p = _partida;
    final compacto = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            _Flechas(onDireccion: _mover),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    style: compacto,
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
                  OutlinedButton.icon(
                    style: compacto,
                    onPressed: _atacar,
                    icon: Icon(
                      p.mana >= Partida.costoAtaque
                          ? Icons.flash_on
                          : Icons.flash_off,
                    ),
                    label: Text(
                      'Atacar',
                      semanticsLabel:
                          'Atacar para marear a ${p.zona.animal.nombre}. '
                          'Cuesta 2 de maná, tienes ${p.mana}',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (final o in Objeto.values)
                        Expanded(
                          child: _BotonObjeto(
                            objeto: o,
                            cantidad: p.inventario[o] ?? 0,
                            onTap: () => _usar(o),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_estado.modo.describePosicion)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: compacto,
                onPressed: _dondeEstoy,
                child: const Text('¿Dónde estoy?'),
              ),
            ),
          ),
        if (_puedeVerDeNoche)
          SwitchListTile(
            dense: true,
            title: const Text('Visión animal', style: TextStyle(fontSize: 16)),
            secondary: const Icon(Icons.visibility),
            value: _visionAnimal,
            onChanged: (_) => _alternarVision(),
          ),
      ],
    );
  }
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

/// Objeto guardado con su cantidad. Con cero se ve apagado y no responde.
class _BotonObjeto extends StatelessWidget {
  const _BotonObjeto({
    required this.objeto,
    required this.cantidad,
    required this.onTap,
  });

  final Objeto objeto;
  final int cantidad;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final hay = cantidad > 0;
    return Semantics(
      button: true,
      enabled: hay,
      label:
          '${objeto.nombre}, tienes $cantidad. ${objeto.poder}: '
          '${objeto.efecto}',
      onTap: hay ? onTap : null,
      excludeSemantics: true,
      child: Tooltip(
        message: '${objeto.poder}: ${objeto.efecto}',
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
                  child: PixelSprite(objeto.sprite, lado: 36),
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

/// Cruceta con botones de 58 px.
class _Flechas extends StatelessWidget {
  const _Flechas({required this.onDireccion});

  final ValueChanged<Direccion> onDireccion;

  Widget _boton(Direccion d, IconData icono, String nombre) => SizedBox.square(
    dimension: 58,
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
          const SizedBox(width: 58),
          _boton(Direccion.derecha, Icons.arrow_forward, 'Derecha'),
        ],
      ),
      _boton(Direccion.abajo, Icons.arrow_downward, 'Abajo'),
    ],
  );
}
