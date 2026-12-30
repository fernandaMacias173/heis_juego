import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/tienda.dart';
import '../servicios/sonido.dart';
import '../tema/movil.dart';
import '../widgets/articulo.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/personaje_interactivo.dart';
import 'pantalla_inventario.dart';

/// Tienda con moneditas del juego: ropa, poderes y nombre. No hay compras con
/// dinero real.
class PantallaTienda extends StatefulWidget {
  const PantallaTienda({super.key});

  @override
  State<PantallaTienda> createState() => _PantallaTiendaState();
}

class _PantallaTiendaState extends State<PantallaTienda> {
  late final AppEstado _estado = AppScope.leer(context);
  late final _nombre = TextEditingController(
    text: _estado.progreso.nombreDe(_estado.heroe),
  );

  /// Prenda que se está probando: no se cobra ni se guarda.
  Prenda? _prueba;

  String get _miNombre => _estado.progreso.nombreDe(_estado.heroe);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _estado.guia.decir(
        'Tienda. Tienes ${_estado.progreso.monedas} monedas. Hay ropa, '
        'poderes y cambio de nombre.',
      );
    });
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  /// Anuncia el resultado de una compra por todos los canales.
  void _anunciar(bool pudo, String compra, int precio) {
    if (!pudo) {
      _estado.guia.vibrar(1);
      final faltan = precio - _estado.progreso.monedas;
      avisar(
        context,
        '${faltan == 1 ? 'Te falta 1 moneda' : 'Te faltan $faltan monedas'}. '
        'Busca en los arbustos y rincones.',
      );
      return;
    }
    _estado.guia.tocar(Efecto.moneda);
    _estado.guia.vibrar(3);
    final logros = _estado
        .recogerLogros()
        .map((l) => ' ¡Logro: ${l.nombre}! +${l.premio} monedas.')
        .join();
    avisar(
      context,
      '$compra Te quedan ${_estado.progreso.monedas} monedas.$logros',
      corto: '$compra$logros',
    );
  }

  /// Tocar una prenda nunca cobra: si es tuya se pone o se quita, y si no,
  /// solo se prueba.
  void _tocarPrenda(Prenda p) {
    if (_estado.progreso.ropa.contains(p)) {
      // Si la prueba tapaba esta prenda, tocarla la vuelve a mostrar.
      final tapada =
          _prueba?.enCabeza == p.enCabeza &&
          _estado.progreso.ropaDe(_estado.heroe).contains(p);
      if (tapada) return _quitarPrueba();
      setState(() => _prueba = null);
      ponerOQuitar(_estado, p);
      return;
    }
    if (_prueba == p) return _quitarPrueba();
    setState(() => _prueba = p);
    _estado.guia.tocar(Efecto.hojas);
    _estado.guia.vibrar(1);
    _estado.guia.decir(
      '$_miNombre se prueba ${p.nombre}. Cuesta ${p.precio} monedas. '
      'Todavía no has gastado nada.',
    );
  }

  void _quitarPrueba() {
    setState(() => _prueba = null);
    _estado.guia.tocar(Efecto.hojas);
    _estado.guia.vibrar(1);
    _estado.guia.decir('$_miNombre vuelve a lo que llevaba puesto.');
  }

  Future<void> _comprarPrenda(Prenda p) async {
    final quedan = _estado.progreso.monedas - p.precio;
    if (quedan >= 0) {
      final pregunta =
          'Cuesta ${p.precio} monedas y te '
          '${quedan == 1 ? 'quedará 1' : 'quedarán $quedan'}.';
      _estado.guia.decir('¿Comprar ${p.nombre}? $pregunta');
      final acepta = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text('¿Comprar ${p.nombre}?'),
          content: Text(pregunta, style: const TextStyle(fontSize: 17)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Ahora no'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sí, comprar'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (acepta != true) {
        _estado.guia.decir('No se compró nada.');
        return;
      }
    }
    final pudo = _estado.comprarPrenda(p);
    if (pudo) setState(() => _prueba = null);
    _anunciar(pudo, '¡Qué bien le queda a $_miNombre! ${p.nombre}.', p.precio);
  }

  void _renombrar() {
    final nuevo = _nombre.text.trim();
    if (nuevo.isEmpty || nuevo == _miNombre) {
      _estado.guia.vibrar(1);
      avisar(context, 'Escribe un nombre nuevo.');
      return;
    }
    FocusScope.of(context).unfocus();
    _anunciar(
      _estado.renombrar(nuevo),
      '¡Ahora se llama $nuevo!',
      precioNombre,
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final colores = Theme.of(context).colorScheme;
    final heroe = estado.heroe;
    return DefaultTabController(
      length: 3,
      child: PopScope(
        // Al salir, el aviso no debe tapar botones de otra pantalla.
        onPopInvokedWithResult: (_, _) =>
            ScaffoldMessenger.of(context).hideCurrentSnackBar(),
        child: PantallaBase(
          titulo: 'Tienda',
          acciones: [
            BotonIr(
              Icons.backpack,
              'Inventario',
              (_) => const PantallaInventario(),
            ),
          ],
          child: ConPersonaje(
            prueba: _prueba,
            child: Column(
              children: [
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: const TabBar(
                    labelStyle: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                    tabs: [
                      Tab(icon: Icon(Icons.checkroom), text: 'Ropa'),
                      Tab(icon: Icon(Icons.auto_awesome), text: 'Poderes'),
                      Tab(icon: Icon(Icons.badge), text: 'Nombre'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      Column(
                        children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.all(12),
                              children: [
                                for (final p in Prenda.values) _prenda(p),
                              ],
                            ),
                          ),
                          if (_prueba case final p?) _barraPrueba(p),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          // Primero el del héroe elegido.
                          _especial(Especial.de(heroe)),
                          for (final e in Especial.values)
                            if (e.heroe != heroe) _especial(e),
                        ],
                      ),
                      ListView(
                        padding: const EdgeInsets.all(16),
                        children: estado.sala != null
                            ? [
                                Text(
                                  'Estás en una sala como ${estado.apodo}. En las '
                                  'salas el apodo es gratis: cámbialo al entrar. '
                                  'El nombre del personaje se cambia jugando solo.',
                                  style: const TextStyle(fontSize: 17),
                                ),
                              ]
                            : [
                                Text(
                                  'Ponle a ${heroe.nombre} el nombre que quieras.',
                                  style: const TextStyle(fontSize: 17),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: _nombre,
                                  maxLength: largoNombre,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    labelText: 'Nombre nuevo',
                                    prefixIcon: Icon(Icons.edit),
                                  ),
                                  onSubmitted: (_) => _renombrar(),
                                ),
                                const SizedBox(height: 8),
                                FilledButton(
                                  onPressed: _renombrar,
                                  child: const Text(
                                    'Cambiar por $precioNombre monedas',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Solo se guarda en este dispositivo.',
                                  style: TextStyle(
                                    color: colores.onSurfaceVariant,
                                  ),
                                ),
                              ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Los dos botones que aparecen mientras se prueba una prenda.
  Widget _barraPrueba(Prenda p) {
    final colores = Theme.of(context).colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Material(
        color: colores.surfaceContainerHighest,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Acostado no cabe; la prenda ya se ve marcada y puesta.
              if (!esApaisado(context)) ...[
                Text(
                  'Probando: ${p.nombre}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: _estiloBarra,
                      onPressed: _quitarPrueba,
                      child: Text(
                        esApaisado(context) ? 'Quitar' : 'Quitar vista previa',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: _estiloBarra,
                      onPressed: () => _comprarPrenda(p),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Flexible(child: Text('Comprar')),
                          const SizedBox(width: 8),
                          Precio(p.precio),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static final _estiloBarra = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 56)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
  );

  Widget _prenda(Prenda p) {
    final mia = _estado.progreso.ropa.contains(p);
    final puesta = _estado.progreso.ropaDe(_estado.heroe).contains(p);
    return Articulo(
      sprite: p.sprite,
      nombre: p.nombre,
      detalle: puesta
          ? 'Lo lleva $_miNombre. Toca para quitar'
          : mia
          ? 'Es tuyo. Toca para poner'
          : _prueba == p
          ? 'Probando. Aún no es tuyo'
          : '${p.enCabeza ? 'Para la cabeza' : 'Para el cuello'}. '
                'Toca para probar',
      marcado: puesta || _prueba == p,
      lateral: mia
          ? Icon(puesta ? Icons.check_circle : Icons.checkroom, size: 30)
          : Precio(p.precio),
      onTap: () => _tocarPrenda(p),
    );
  }

  Widget _especial(Especial e) {
    final tengo = _estado.progreso.especiales[e] ?? 0;
    return Articulo(
      sprite: e.sprite,
      nombre: '${e.nombre}: ${e.poder.toLowerCase()}',
      detalle:
          'Para ${_estado.progreso.nombreDe(e.heroe)}: ${e.efecto}. '
          'Tienes $tengo.',
      marcado: e.heroe == _estado.heroe,
      lateral: const Precio(Especial.precio),
      onTap: () => _anunciar(
        _estado.comprarEspecial(e),
        '¡${e.nombre} en tu bolsa!',
        Especial.precio,
      ),
    );
  }
}
