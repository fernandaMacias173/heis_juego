import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/heroe.dart';
import '../modelos/modo_acceso.dart';
import '../modelos/mundo.dart';
import '../modelos/sala.dart';
import '../modelos/tienda.dart';
import '../servicios/guia_service.dart';
import '../servicios/sala_service.dart';
import 'progreso.dart';
import 'records.dart';

/// Estado global: perfil, héroe elegido y sala actual.
class AppEstado extends ChangeNotifier {
  AppEstado({
    required this.guia,
    required this.salas,
    this.ahora = DateTime.now,
  });

  final GuiaService guia;
  final SalaService salas;

  /// Se puede fijar en las pruebas del regalo diario.
  final DateTime Function() ahora;

  ModoAcceso modo = ModoAcceso.estandar;
  String nombre = '';
  String correo = '';
  String _apodo = '';
  Heroe heroe = Heroe.doki;
  Sala? sala;
  Progreso progreso = const Progreso();
  Records records = const Records();

  /// `false` hasta que alguien elige un modo por primera vez.
  bool modoElegido = false;

  bool _paredOpcional = false;

  /// El peligro que avanza: fijo en Estándar, opcional en los demás.
  bool get pared => modo.paredObligatoria || _paredOpcional;

  final _idJugador = '${Random().nextInt(1 << 31)}';
  StreamSubscription<Sala>? _escucha;

  /// Apodo para las salas; si no se elige otro, es el nombre del perfil.
  String get apodo => _apodo.isEmpty ? nombre : _apodo;

  /// Con qué nombre se guardan los récords.
  String get perfil => sala == null ? nombre : apodo;

  /// Logros recién premiados que falta celebrar en pantalla.
  final _logrosNuevos = <Logro>[];

  Jugador get _yo => Jugador(id: _idJugador, nombre: apodo, heroe: heroe);

  Future<void> cargar() async {
    final datos = await SharedPreferences.getInstance();
    nombre = datos.getString('nombre') ?? '';
    correo = datos.getString('correo') ?? '';
    _apodo = datos.getString('apodo') ?? '';
    heroe = Heroe.values.asNameMap()[datos.getString('heroe')] ?? heroe;
    modo = ModoAcceso.values.asNameMap()[datos.getString('modo')] ?? modo;
    modoElegido = datos.containsKey('modo');
    _paredOpcional = datos.getBool('pared') ?? false;
    progreso = Progreso.deTexto(datos.getString('progreso'));
    records = Records.deTexto(datos.getString('records'));
    guia.usarModo(modo);
    // La primera vez no sabemos quién juega: la voz debe estar encendida.
    if (!modoElegido) guia.vozActiva.value = true;
  }

  Future<void> cambiarPared(bool activa) async {
    _paredOpcional = activa;
    notifyListeners();
    final datos = await SharedPreferences.getInstance();
    await datos.setBool('pared', activa);
  }

  Future<void> guardarResultado(
    int nivel,
    int estrellas,
    Map<Objeto, int> inventario,
    Map<Especial, int> especiales,
  ) => _guardar(
    progreso
        .conResultado(nivel, estrellas, inventario)
        .con(especiales: {...progreso.especiales, ...especiales}),
  );

  /// Victoria en un turno de la sala: todos empiezan sin objetos ni ventajas,
  /// así que lo que sobró se suma a la mochila.
  Future<void> guardarTurno(
    int nivel,
    int estrellas,
    Map<Objeto, int> objetos,
    Especial especial,
    int especiales,
  ) => _guardar(
    progreso
        .conResultado(nivel, estrellas, {
          for (final o in Objeto.values)
            o: (progreso.inventario[o] ?? 0) + (objetos[o] ?? 0),
        }, gastaVentaja: false)
        .con(
          especiales: {
            ...progreso.especiales,
            especial: (progreso.especiales[especial] ?? 0) + especiales,
          },
        ),
  );

  // --- Monedas y tienda ----------------------------------------------------

  /// Las monedas se guardan al encontrarlas, aunque luego se pierda el nivel.
  Future<void> sumarMonedas(int cantidad) =>
      _guardar(progreso.con(monedas: progreso.monedas + cantidad));

  /// Cobra [precio] y guarda [nuevo]. Devuelve `false` si no alcanza.
  bool _pagar(int precio, Progreso nuevo) {
    if (progreso.monedas < precio) return false;
    unawaited(_guardar(nuevo.con(monedas: progreso.monedas - precio)));
    return true;
  }

  /// Compra una prenda y se la pone al héroe elegido.
  bool comprarPrenda(Prenda prenda) =>
      !progreso.ropa.contains(prenda) &&
      _pagar(
        prenda.precio,
        progreso.con(ropa: {...progreso.ropa, prenda}).conPrenda(heroe, prenda),
      );

  /// Pone o quita una prenda ya comprada.
  void vestir(Prenda prenda) {
    if (!progreso.ropa.contains(prenda)) return;
    unawaited(_guardar(progreso.conPrenda(heroe, prenda)));
  }

  bool comprarEspecial(Especial especial) => _pagar(
    Especial.precio,
    progreso.con(
      especiales: {
        ...progreso.especiales,
        especial: (progreso.especiales[especial] ?? 0) + 1,
      },
    ),
  );

  /// Cambia el nombre del héroe elegido.
  bool renombrar(String nuevo) => _pagar(
    precioNombre,
    progreso.con(nombres: {...progreso.nombres, heroe: nuevo.trim()}),
  );

  String get _hoy => ahora().toIso8601String().substring(0, 10);
  bool get regaloListo => progreso.regalo != _hoy;

  void abrirRegalo() {
    if (!regaloListo) return;
    unawaited(
      _guardar(
        progreso.con(monedas: progreso.monedas + monedasRegalo, regalo: _hoy),
      ),
    );
  }

  /// Entrega los logros pendientes de celebrar y los da por vistos.
  List<Logro> recogerLogros() {
    final nuevos = [..._logrosNuevos];
    _logrosNuevos.clear();
    return nuevos;
  }

  /// Anota la marca del perfil actual, o la de [de], y dice qué mejoró.
  Future<Mejora> anotarMarca(int nivel, Marca marca, {String? de}) async {
    final quien = de ?? perfil;
    final mejora = records.comparar(quien, nivel, marca);
    records = records.con(quien, nivel, marca);
    notifyListeners();
    final datos = await SharedPreferences.getInstance();
    await datos.setString('records', records.aTexto());
    return mejora;
  }

  Future<void> elegirVentaja(Ventaja ventaja) =>
      _guardar(progreso.conVentaja(ventaja));

  Future<void> _guardar(Progreso nuevo) async {
    final logrados = [
      for (final l in Logro.values)
        if (!nuevo.logros.contains(l) && l.cumplido(nuevo)) l,
    ];
    _logrosNuevos.addAll(logrados);
    progreso = nuevo.con(
      logros: {...nuevo.logros, ...logrados},
      monedas: logrados.fold<int>(nuevo.monedas, (a, l) => a + l.premio),
    );
    notifyListeners();
    final datos = await SharedPreferences.getInstance();
    await datos.setString('progreso', progreso.aTexto());
  }

  Future<void> elegirModo(ModoAcceso nuevo) async {
    modo = nuevo;
    modoElegido = true;
    guia.usarModo(nuevo);
    notifyListeners();
    final datos = await SharedPreferences.getInstance();
    await datos.setString('modo', nuevo.name);
  }

  /// Guarda el perfil solo en este dispositivo.
  Future<void> entrar(String nuevoNombre, String nuevoCorreo) async {
    nombre = nuevoNombre.trim();
    correo = nuevoCorreo.trim();
    notifyListeners();
    final datos = await SharedPreferences.getInstance();
    await datos.setString('nombre', nombre);
    await datos.setString('correo', correo);
  }

  /// El invitado no guarda nombre ni correo; el avance del juego sí queda.
  void entrarComoInvitado() {
    nombre = 'Invitado';
    correo = '';
    notifyListeners();
  }

  Future<void> elegirHeroe(Heroe nuevo) async {
    heroe = nuevo;
    notifyListeners();
    final actual = sala;
    if (actual != null) await salas.actualizar(actual.codigo, _yo);
    final datos = await SharedPreferences.getInstance();
    await datos.setString('heroe', nuevo.name);
  }

  /// Cambiar el apodo es gratis. Vacío vuelve al nombre del perfil.
  Future<void> usarApodo(String nuevo) async {
    _apodo = nuevo.trim() == nombre ? '' : nuevo.trim();
    notifyListeners();
    final datos = await SharedPreferences.getInstance();
    await datos.setString('apodo', _apodo);
  }

  Future<void> crearSala() async => _entrarASala(await salas.crear(_yo));

  Future<void> unirseASala(String codigo) async =>
      _entrarASala(await salas.unirse(codigo, _yo));

  /// Amigos que juegan por turnos en este mismo dispositivo.
  final _amigos = <String>{};

  bool esAmigo(String id) => _amigos.contains(id);

  /// Suma a la sala a alguien que jugará por turnos en este dispositivo.
  Future<void> agregarAmigo(String nuevo, Heroe suHeroe) async {
    final actual = sala;
    if (actual == null) return;
    final nombre = nuevo.trim();
    if (nombre.isEmpty) throw const SalaException('Escribe su apodo.');
    if (actual.jugadores.any(
      (j) => j.nombre.toLowerCase() == nombre.toLowerCase(),
    )) {
      throw const SalaException('Ese apodo ya está en la sala. Prueba otro.');
    }
    final amigo = Jugador(
      id: 'amigo${Random().nextInt(1 << 31)}',
      nombre: nombre,
      heroe: suHeroe,
    );
    sala = await salas.unirse(actual.codigo, amigo);
    _amigos.add(amigo.id);
    notifyListeners();
  }

  Future<void> quitarAmigo(String id) async {
    final actual = sala;
    if (actual == null || !_amigos.remove(id)) return;
    await salas.salir(actual.codigo, id);
  }

  Future<void> salirDeSala() async {
    final actual = sala;
    if (actual == null) return;
    sala = null;
    notifyListeners();
    await _escucha?.cancel();
    for (final id in [..._amigos, _idJugador]) {
      await salas.salir(actual.codigo, id);
    }
    _amigos.clear();
  }

  void _entrarASala(Sala nueva) {
    sala = nueva;
    _escucha?.cancel();
    _escucha = salas.observar(nueva.codigo).listen((s) {
      sala = s;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _escucha?.cancel();
    super.dispose();
  }
}

/// Da acceso al estado desde cualquier pantalla: `AppScope.of(context)`.
class AppScope extends InheritedNotifier<AppEstado> {
  const AppScope({super.key, required AppEstado estado, required super.child})
    : super(notifier: estado);

  static AppEstado of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Para usar en initState o en acciones: no reconstruye el widget.
  static AppEstado leer(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
