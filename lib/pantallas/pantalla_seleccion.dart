import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import '../modelos/sala.dart';
import '../modelos/tienda.dart';
import '../servicios/sala_service.dart';
import '../tema/movil.dart';
import '../widgets/heroe_vestido.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/tarjeta_opcion.dart';
import 'escucha_sala.dart';
import 'pantalla_mapa.dart';

/// Pantalla 3. Modo de juego (solo o en sala) y héroe.
class PantallaSeleccion extends StatefulWidget {
  const PantallaSeleccion({super.key});

  @override
  State<PantallaSeleccion> createState() => _PantallaSeleccionState();
}

class _PantallaSeleccionState extends State<PantallaSeleccion> {
  late final AppEstado _estado = AppScope.leer(context);
  late final _codigo = TextEditingController(text: _estado.ultimoCodigo);
  late final _apodo = TextEditingController(text: _estado.apodo);
  late bool _conAmigos = _estado.sala != null;
  bool _conectando = false;

  /// Para avisar quién entra o sale de una sala en línea.
  Map<String, String> _presentes = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _estado.guia.decir(
        'Hola, ${_estado.nombre}. Elige si juegas solo o con amigos, y luego '
        'tu personaje.',
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sala = AppScope.of(context).sala;
    final ahora = {
      if (sala != null && sala.enLinea)
        for (final j in sala.jugadores) j.id: j.nombre,
    };
    final antes = _presentes;
    _presentes = ahora;
    if (antes.isEmpty || ahora.isEmpty) return; // Acabo de entrar o de salir.
    final cambios = [
      for (final j in ahora.entries)
        if (!antes.containsKey(j.key)) '${j.value} entró a la sala.',
      for (final j in antes.entries)
        if (!ahora.containsKey(j.key)) '${j.value} salió de la sala.',
    ];
    if (cambios.isEmpty || !(ModalRoute.isCurrentOf(context) ?? true)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _estado.guia.vibrar(2);
      avisar(context, cambios.join(' '));
    });
  }

  @override
  void dispose() {
    _codigo.dispose();
    _apodo.dispose();
    super.dispose();
  }

  void _elegirModalidad(bool conAmigos) {
    setState(() => _conAmigos = conAmigos);
    if (!conAmigos) _estado.salirDeSala();
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      conAmigos
          ? 'Sala con amigos. Elige tu apodo, es gratis. Luego crea una sala '
                'o escribe un código.'
          : 'Jugar solo.',
    );
  }

  /// Crea o busca la sala y anuncia el resultado.
  Future<void> _abrirSala(Future<void> Function() accion) async {
    if (_conectando) return;
    setState(() => _conectando = true);
    try {
      await _estado.usarApodo(_apodo.text);
      await accion();
      final sala = _estado.sala!;
      _estado.guia.vibrar(2);
      // Separado por comas para que la voz lo deletree.
      _estado.guia.decir(
        'Estás en la sala ${sala.codigo.split('').join(', ')}. '
        '${sala.jugadores.length} de ${Sala.maxJugadores} jugadores.',
      );
    } on SalaException catch (e) {
      _estado.guia.vibrar(3);
      if (mounted) avisar(context, e.mensaje);
    } finally {
      if (mounted) setState(() => _conectando = false);
    }
  }

  void _elegirHeroe(Heroe heroe) {
    _estado.elegirHeroe(heroe);
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      '${_estado.progreso.nombreDe(heroe)}. ${heroe.historia} ${heroe.habilidad}: ${heroe.efecto}.',
    );
  }

  void _jugar() {
    if (_conAmigos && _estado.sala == null) {
      _estado.guia.vibrar(3);
      avisar(context, 'Primero crea una sala o únete con un código.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: rutaMapa,
        builder: (_) => const PantallaMapa(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final colores = Theme.of(context).colorScheme;
    final enLinea = estado.salasEnLinea != null;
    final apaisado = esApaisado(context);
    final modalidades = [
      TarjetaOpcion(
        titulo: 'Jugar solo',
        detalle: 'Explora a tu ritmo',
        elegida: !_conAmigos,
        lateral: Icon(Icons.person, size: 44, color: colores.primary),
        onTap: () => _elegirModalidad(false),
      ),
      TarjetaOpcion(
        titulo: 'Sala con amigos',
        detalle: 'Hasta 4 jugadores con un código',
        elegida: _conAmigos,
        lateral: Icon(Icons.groups, size: 44, color: colores.primary),
        onTap: () => _elegirModalidad(true),
      ),
    ];
    final heroes = [
      for (final heroe in Heroe.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TarjetaOpcion(
            titulo: estado.progreso.nombreDe(heroe),
            detalle: heroe.historia,
            extra: '${heroe.habilidad}: ${heroe.efecto}',
            elegida: estado.heroe == heroe,
            lateral: HeroeVestido(heroe, lado: 72, fase: heroe.index * .25),
            onTap: () => _elegirHeroe(heroe),
          ),
        ),
    ];
    final lista = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (apaisado && MediaQuery.sizeOf(context).width >= 720)
          EnColumnas(columnas: 2, children: modalidades)
        else ...[
          modalidades[0],
          const SizedBox(height: 10),
          modalidades[1],
        ],
        if (_conAmigos)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: estado.sala == null
                ? _formularioSala()
                : _DetalleSala(sala: estado.sala!),
          ),
        if (_conAmigos && !(estado.sala?.enLinea ?? enLinea))
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Esta sala es solo de este dispositivo: agrega a tus '
              'amigos y jueguen por turnos pasándose el teléfono. Al '
              'final de cada refugio hay podio.',
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: Semantics(
            header: true,
            child: const Text(
              'Elige tu personaje',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        ...heroes,
      ],
    );
    final boton = FilledButton(
      onPressed: _jugar,
      child: Text('Jugar con ${estado.progreso.nombreDe(estado.heroe)}'),
    );
    return PantallaBase(
      titulo: 'Prepara tu aventura',
      anchoMaximo: apaisado ? 960 : 720,
      child: apaisado
          // El botón va al lado para no quitarle alto a la lista.
          ? Row(
              children: [
                Expanded(child: lista),
                SizedBox(
                  width: 168,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(4, 20, 12, 8),
                      child: Column(
                        children: [
                          HeroeVestido(estado.heroe, lado: 72),
                          const SizedBox(height: 10),
                          SizedBox(width: double.infinity, child: boton),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(child: lista),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(width: double.infinity, child: boton),
                ),
              ],
            ),
    );
  }

  Widget _formularioSala() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _apodo,
        maxLength: largoNombre,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Tu apodo en la sala (gratis)',
          prefixIcon: Icon(Icons.badge),
        ),
      ),
      const SizedBox(height: 4),
      if (_estado.salasEnLinea == null)
        FilledButton.icon(
          onPressed: _crearPorTurnos,
          icon: const Icon(Icons.add),
          label: const Text('Crear sala'),
        )
      else
        ..._enLinea(),
    ],
  );

  void _crearPorTurnos() => _abrirSala(_estado.crearSala);

  List<Widget> _enLinea() => [
    FilledButton.icon(
      onPressed: _conectando
          ? null
          : () => _abrirSala(() => _estado.crearSala(enLinea: true)),
      icon: const Icon(Icons.wifi),
      label: Text(_conectando ? 'Conectando…' : 'Crear sala en línea'),
    ),
    const SizedBox(height: 16),
    TextField(
      controller: _codigo,
      maxLength: 4,
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(
        labelText: 'Código de tu amigo',
        prefixIcon: Icon(Icons.key),
      ),
      onSubmitted: (_) => _unirse(),
    ),
    OutlinedButton(
      onPressed: _conectando ? null : _unirse,
      child: const Text('Unirme'),
    ),
    const SizedBox(height: 20),
    const Text(
      '¿Sin internet o con un solo teléfono?',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 16),
    ),
    const SizedBox(height: 8),
    OutlinedButton.icon(
      onPressed: _conectando ? null : _crearPorTurnos,
      icon: const Icon(Icons.phone_android),
      label: const Text('Jugar por turnos aquí'),
    ),
  ];

  void _unirse() => _abrirSala(() => _estado.unirseASala(_codigo.text));
}

/// Código grande, jugadores conectados y puestos libres.
class _DetalleSala extends StatelessWidget {
  const _DetalleSala({required this.sala});

  final Sala sala;

  Future<void> _agregar(BuildContext context) async {
    final estado = AppScope.leer(context);
    final nombre = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoAmigo(estado),
    );
    if (nombre == null || !context.mounted) return;
    estado.guia.vibrar(2);
    avisar(context, '$nombre ya está en la sala.');
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final estado = AppScope.of(context);
    final puestos = [
      for (var i = 0; i < Sala.maxJugadores; i++)
        if (i < sala.jugadores.length)
          ListTile(
            leading: PixelSprite(sala.jugadores[i].heroe.sprite, lado: 40),
            title: Text(sala.jugadores[i].nombre),
            subtitle: Text(sala.jugadores[i].heroe.nombre),
            trailing: estado.esAmigo(sala.jugadores[i].id)
                ? IconButton(
                    tooltip: 'Quitar a ${sala.jugadores[i].nombre}',
                    onPressed: () => estado.quitarAmigo(sala.jugadores[i].id),
                    icon: const Icon(Icons.close),
                  )
                : null,
          )
        else
          const ListTile(
            leading: Icon(Icons.person_add_alt, size: 40),
            title: Text('Puesto libre'),
          ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Código de la sala', textAlign: TextAlign.center),
        Text(
          sala.codigo,
          semanticsLabel: sala.codigo.split('').join(', '),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 44,
            letterSpacing: 10,
            fontWeight: FontWeight.w900,
            color: colores.primary,
          ),
        ),
        if (esApaisado(context))
          EnColumnas(columnas: 2, children: puestos)
        else
          ...puestos,
        if (sala.enLinea)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              estado.soyAnfitrion
                  ? 'Díctales el código. Elige el refugio en el mapa y empezarán '
                        'a la vez, cada quien en su teléfono.'
                  : '${sala.anfitrion.nombre} elige el refugio. La partida '
                        'empezará sola en tu teléfono.',
              textAlign: TextAlign.center,
            ),
          )
        else if (!sala.llena) ...[
          FilledButton.icon(
            onPressed: () => _agregar(context),
            icon: const Icon(Icons.group_add),
            label: const Text('Agregar amigo'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          onPressed: AppScope.of(context).salirDeSala,
          child: const Text('Salir de la sala'),
        ),
      ],
    );
  }
}

/// Apodo y personaje de quien jugará por turnos en este dispositivo.
class _DialogoAmigo extends StatefulWidget {
  const _DialogoAmigo(this.estado);

  final AppEstado estado;

  @override
  State<_DialogoAmigo> createState() => _DialogoAmigoState();
}

class _DialogoAmigoState extends State<_DialogoAmigo> {
  final _apodo = TextEditingController();
  Heroe _heroe = Heroe.violeta;
  String? _error;

  @override
  void dispose() {
    _apodo.dispose();
    super.dispose();
  }

  Future<void> _aceptar() async {
    try {
      await widget.estado.agregarAmigo(_apodo.text, _heroe);
      if (mounted) Navigator.pop(context, _apodo.text.trim());
    } on SalaException catch (e) {
      widget.estado.guia.vibrar(3);
      widget.estado.guia.decir(e.mensaje);
      if (mounted) setState(() => _error = e.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Agregar amigo'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _apodo,
          autofocus: true,
          maxLength: largoNombre,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Su apodo',
            errorText: _error,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _aceptar(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final h in Heroe.values)
              ChoiceChip(
                avatar: PixelSprite(h.sprite, lado: 24),
                label: Text(widget.estado.progreso.nombreDe(h)),
                selected: _heroe == h,
                onSelected: (_) => setState(() => _heroe = h),
              ),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _aceptar, child: const Text('Agregar')),
    ],
  );
}
