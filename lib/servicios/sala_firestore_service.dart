import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../estado/records.dart';
import '../modelos/heroe.dart';
import '../modelos/podio.dart';
import '../modelos/sala.dart';
import '../modelos/tienda.dart';
import 'firebase_opciones.dart';
import 'sala_service.dart';

/// Salas por internet. Cada sala es un solo documento, `salas/{codigo}`, con
/// los jugadores y sus resultados: un cambio cuesta una lectura por teléfono.
/// Solo se suben apodo, personaje, ropa y resultados; nunca el correo ni el
/// modo de accesibilidad.
class SalaFirestoreService implements SalaService {
  SalaFirestoreService(this._opciones);

  static const _espera = Duration(seconds: 12);
  static const _duracion = Duration(days: 2);

  final FirebaseOptions _opciones;
  Future<String>? _sesion;

  @override
  bool get enLinea => true;

  DocumentReference<Map<String, dynamic>> _doc(String codigo) =>
      FirebaseFirestore.instance.collection('salas').doc(codigo);

  /// Firebase arranca la primera vez que se usa una sala, para que abrir el
  /// juego siga siendo rápido y funcione sin internet.
  @override
  Future<String> identificarse() => _conRed(() async {
    try {
      return await (_sesion ??= _iniciar());
    } catch (_) {
      _sesion = null; // Que se pueda reintentar.
      rethrow;
    }
  });

  Future<String> _iniciar() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: _opciones);
      if (usarEmulador) {
        await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
        FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8787);
      }
    }
    final auth = FirebaseAuth.instance;
    // Sesión anónima: identifica al dispositivo sin pedir ningún dato.
    final usuario =
        await auth.authStateChanges().first ??
        (await auth.signInAnonymously()).user!;
    return usuario.uid;
  }

  /// Convierte los fallos de Firebase en mensajes claros.
  Future<T> _conRed<T>(Future<T> Function() accion) async {
    try {
      return await accion().timeout(_espera);
    } on SalaException {
      rethrow;
    } catch (e) {
      debugPrint('Sala en línea: $e');
      final codigo = e is FirebaseException ? e.code : '';
      final sinRed =
          e is TimeoutException ||
          const {
            'unavailable',
            'network-request-failed',
            'deadline-exceeded',
            'script-load-failed', // En web, Firebase se descarga al usarlo.
          }.contains(codigo);
      throw SalaException(
        sinRed
            ? 'No hay conexión con las salas. Revisa tu internet o jueguen '
                  'por turnos en este teléfono.'
            : 'No se pudo abrir la sala en línea'
                  '${codigo.isEmpty ? '' : ' ($codigo)'}. Mientras tanto, '
                  'pueden jugar por turnos en este teléfono.',
      );
    }
  }

  static Map<String, Object?> _datosJugador(Jugador j) => {
    'nombre': String.fromCharCodes(j.nombre.runes.take(20)),
    'heroe': j.heroe.name,
    'ropa': [for (final p in j.ropa ?? const <Prenda>{}) p.name],
  };

  static Map<String, Object?> _datosEntrada(Jugador j, [int? entro]) => {
    ..._datosJugador(j),
    'entro': entro ?? DateTime.now().millisecondsSinceEpoch,
  };

  static int _entro(Object? jugador) => switch (jugador) {
    {'entro': final int n} => n,
    _ => 0,
  };

  /// El orden de llegada decide quién manda en la sala: quien vuelve conserva
  /// su lugar, y nadie se cuela por tener el reloj atrasado.
  static int _llegada(Object? jugadores, String id) {
    final todos = jugadores is Map ? jugadores : const <String, Object?>{};
    if (todos.containsKey(id)) return _entro(todos[id]);
    return todos.values.fold(
      DateTime.now().millisecondsSinceEpoch,
      (a, j) => max(a, _entro(j) + 1),
    );
  }

  @override
  Future<Sala> crear(Jugador anfitrion) => _conRed(() async {
    final azar = Random.secure();
    while (true) {
      final codigo = codigoAlAzar(azar);
      final creada = await FirebaseFirestore.instance.runTransaction((t) async {
        if ((await t.get(_doc(codigo))).exists) return false;
        t.set(_doc(codigo), {
          'vence': Timestamp.fromDate(DateTime.now().add(_duracion)),
          'jugadores': {anfitrion.id: _datosEntrada(anfitrion)},
          'resultados': <String, Object?>{},
        });
        return true;
      });
      if (creada) {
        return Sala(codigo: codigo, jugadores: [anfitrion], enLinea: true);
      }
    }
  });

  @override
  Future<Sala> unirse(String codigo, Jugador jugador) => _conRed(() async {
    final clave = codigo.trim().toUpperCase();
    const noEsta = SalaException('No encontramos esa sala. Revisa el código.');
    if (!esCodigo(clave)) throw noEsta;
    // La transacción evita que entren cinco si dos se unen a la vez.
    return FirebaseFirestore.instance.runTransaction((t) async {
      final doc = await t.get(_doc(clave));
      final datos = doc.data();
      if (datos == null) throw noEsta;
      final vence = datos['vence'];
      if (vence is! Timestamp || vence.toDate().isBefore(DateTime.now())) {
        throw const SalaException('Esa sala ya terminó. Creen una nueva.');
      }
      final sala = leerSala(clave, datos);
      final otros = [
        for (final j in sala.jugadores)
          if (j.id != jugador.id) j,
      ];
      if (otros.length >= Sala.maxJugadores) {
        throw const SalaException('La sala ya tiene 4 jugadores.');
      }
      if (otros.any(
        (j) => j.nombre.toLowerCase() == jugador.nombre.toLowerCase(),
      )) {
        throw const SalaException('Ese apodo ya está en la sala. Prueba otro.');
      }
      t.update(_doc(clave), {
        FieldPath(['jugadores', jugador.id]): _datosEntrada(
          jugador,
          _llegada(datos['jugadores'], jugador.id),
        ),
      });
      final estaba = sala.jugadores.any((j) => j.id == jugador.id);
      return Sala(
        codigo: clave,
        jugadores: [
          for (final j in sala.jugadores) j.id == jugador.id ? jugador : j,
          if (!estaba) jugador,
        ],
        enLinea: true,
        resultados: sala.resultados,
        inicio: sala.inicio,
      );
    });
  });

  @override
  Future<void> actualizar(String codigo, Jugador jugador) =>
      _doc(codigo).update({
        for (final e in _datosJugador(jugador).entries)
          FieldPath(['jugadores', jugador.id, e.key]): e.value,
      });

  /// Si falla la red, Firestore lo guarda y lo sube al volver la conexión.
  @override
  Future<void> publicar(
    String codigo,
    String idJugador,
    String clave,
    Resultado r,
  ) => _doc(codigo).update({
    FieldPath(['resultados', idJugador, clave]): {
      ..._datosJugador(r.jugador),
      'puntos': r.marca?.puntos,
      'tiempo': r.marca?.tiempo,
      'tesoros': r.tesoros,
      'objetos': r.objetos,
      'monedas': r.monedas,
    },
  });

  /// Una sola escritura. Es transacción porque falla si no hay internet, en vez
  /// de dar la salida mucho después.
  @override
  Future<void> iniciar(String codigo, int nivel) => _conRed(
    () => FirebaseFirestore.instance.runTransaction((t) async {
      final datos = (await t.get(_doc(codigo))).data();
      if (datos == null) {
        throw const SalaException('Esa sala ya terminó. Creen una nueva.');
      }
      t.update(_doc(codigo), {
        'inicio': {
          'nivel': nivel,
          'vuelta': leerSala(codigo, datos).vueltaNueva(nivel),
          'en': FieldValue.serverTimestamp(),
        },
      });
    }),
  );

  /// El último en salir borra la sala.
  @override
  Future<void> salir(String codigo, String idJugador) =>
      FirebaseFirestore.instance.runTransaction((t) async {
        final datos = (await t.get(_doc(codigo))).data();
        final jugadores = datos?['jugadores'];
        if (jugadores is! Map || !jugadores.containsKey(idJugador)) return;
        if (jugadores.length == 1) {
          t.delete(_doc(codigo));
        } else {
          t.update(_doc(codigo), {
            FieldPath(['jugadores', idJugador]): FieldValue.delete(),
          });
        }
      });

  @override
  Stream<Sala> observar(String codigo) =>
      _doc(codigo)
          .snapshots()
          .where((d) => d.data() != null)
          .map((d) => leerSala(codigo, d.data()!));
}

/// Lee el documento sin confiar en él: lo escribieron otros teléfonos, quizá
/// con otra versión del juego.
@visibleForTesting
Sala leerSala(String codigo, Map<String, dynamic> datos) {
  Map<dynamic, dynamic> mapa(Object? v) => v is Map ? v : const {};
  int entero(Object? v) => v is num ? max(0, v.toInt()) : 0;
  Jugador jugador(String id, Map<dynamic, dynamic> d) => Jugador(
    id: id,
    nombre: d['nombre'] is String ? d['nombre'] as String : '¿?',
    heroe: Heroe.values.asNameMap()[d['heroe']] ?? Heroe.doki,
    ropa: {
      if (d['ropa'] case final List<dynamic> ropa)
        for (final p in ropa) ?Prenda.values.asNameMap()[p],
    },
  );

  final entradas = mapa(datos['jugadores']).entries.toList()
    ..sort(
      (a, b) =>
          entero(mapa(a.value)['entro'])
              .compareTo(entero(mapa(b.value)['entro'])),
    );
  final resultados = <String, Map<String, Resultado>>{};
  for (final MapEntry(key: id, value: suyos) in mapa(
    datos['resultados'],
  ).entries) {
    for (final MapEntry(key: clave, value: r) in mapa(suyos).entries) {
      if (Sala.leerClave('$clave') == null) continue;
      final d = mapa(r);
      (resultados['$clave'] ??= {})['$id'] = Resultado(
        jugador: jugador('$id', d),
        marca: d['puntos'] is num && d['tiempo'] is num
            ? Marca(tiempo: entero(d['tiempo']), puntos: entero(d['puntos']))
            : null,
        tesoros: entero(d['tesoros']),
        objetos: entero(d['objetos']),
        monedas: entero(d['monedas']),
      );
    }
  }
  final inicio = switch (datos['inicio']) {
    {
      'nivel': final int nivel,
      'vuelta': final int vuelta,
      'en': final Timestamp en,
    }
        when Sala.leerClave(Sala.claveDe(nivel, vuelta)) != null =>
      Inicio(nivel: nivel, vuelta: vuelta, en: en.millisecondsSinceEpoch),
    _ => null,
  };
  return Sala(
    codigo: codigo,
    enLinea: true,
    inicio: inicio,
    jugadores: [for (final e in entradas) jugador('${e.key}', mapa(e.value))],
    resultados: resultados,
  );
}
