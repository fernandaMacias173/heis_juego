import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../modelos/heroe.dart';
import '../modelos/modo_acceso.dart';
import '../modelos/sala.dart';
import '../servicios/guia_service.dart';
import '../servicios/sala_service.dart';

/// Estado global: perfil, héroe elegido y sala actual.
class AppEstado extends ChangeNotifier {
  AppEstado({required this.guia, required this.salas});

  final GuiaService guia;
  final SalaService salas;

  ModoAcceso modo = ModoAcceso.estandar;
  String nombre = '';
  String correo = '';
  Heroe heroe = Heroe.doki;
  Sala? sala;

  final _idJugador = '${Random().nextInt(1 << 31)}';
  StreamSubscription<Sala>? _escucha;

  Jugador get _yo => Jugador(id: _idJugador, nombre: nombre, heroe: heroe);

  Future<void> cargar() async {
    final datos = await SharedPreferences.getInstance();
    nombre = datos.getString('nombre') ?? '';
    correo = datos.getString('correo') ?? '';
    modo = ModoAcceso.values.asNameMap()[datos.getString('modo')] ?? modo;
    guia.usarModo(modo);
  }

  Future<void> elegirModo(ModoAcceso nuevo) async {
    modo = nuevo;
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

  /// El invitado no deja nada guardado.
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
  }

  Future<void> crearSala() async => _entrarASala(await salas.crear(_yo));

  Future<void> unirseASala(String codigo) async =>
      _entrarASala(await salas.unirse(codigo, _yo));

  Future<void> salirDeSala() async {
    final actual = sala;
    if (actual == null) return;
    sala = null;
    notifyListeners();
    await _escucha?.cancel();
    await salas.salir(actual.codigo, _idJugador);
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
