import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/mundo.dart';
import '../modelos/tienda.dart';
import '../servicios/sonido.dart';
import '../tema/movil.dart';
import '../widgets/articulo.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/personaje_interactivo.dart';
import 'pantalla_tienda.dart';

/// Pone o quita una prenda que ya es del jugador y lo cuenta.
void ponerOQuitar(AppEstado estado, Prenda p) {
  estado.vestir(p);
  final puesta = estado.progreso.ropaDe(estado.heroe).contains(p);
  estado.guia.tocar(Efecto.hojas);
  estado.guia.vibrar(1);
  estado.guia.decir('${p.nombre}: ${puesta ? 'puesto' : 'guardado'}.');
}

/// Botón de la barra para pasar de la tienda al inventario y viceversa. La
/// reemplaza, para que «Atrás» siempre vuelva al mapa.
class BotonIr extends StatelessWidget {
  const BotonIr(this.icono, this.texto, this.pantalla, {super.key});

  final IconData icono;
  final String texto;
  final WidgetBuilder pantalla;

  void _ir(BuildContext context) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: pantalla));
  }

  @override
  Widget build(BuildContext context) {
    // En teléfonos angostos solo cabe el ícono junto al título.
    if (esMovil(context) && MediaQuery.sizeOf(context).width < 380) {
      return IconButton(
        tooltip: texto,
        onPressed: () => _ir(context),
        icon: Icon(icono),
      );
    }
    return TextButton.icon(
      onPressed: () => _ir(context),
      icon: Icon(icono),
      label: Text(
        texto,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      ),
    );
  }
}

/// Armario con la ropa comprada y mochila con lo encontrado al explorar.
class PantallaInventario extends StatefulWidget {
  const PantallaInventario({super.key});

  @override
  State<PantallaInventario> createState() => _PantallaInventarioState();
}

class _PantallaInventarioState extends State<PantallaInventario> {
  late final AppEstado _estado = AppScope.leer(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prendas = _estado.progreso.ropa.length;
      _estado.guia.decir(
        'Inventario. Tienes ${prendas == 1 ? '1 prenda' : '$prendas prendas'} '
        'en el armario. En la mochila están tus frutas, monedas y objetos '
        'especiales.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final progreso = AppScope.of(context).progreso;
    return DefaultTabController(
      length: 2,
      child: PantallaBase(
        titulo: 'Inventario',
        acciones: [
          BotonIr(Icons.storefront, 'Tienda', (_) => const PantallaTienda()),
        ],
        child: ConPersonaje(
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
                    Tab(icon: Icon(Icons.checkroom), text: 'Mi ropa'),
                    Tab(icon: Icon(Icons.backpack), text: 'Mochila'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        if (progreso.ropa.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text(
                              'Tu armario está vacío. En la tienda puedes '
                              'probarte la ropa gratis antes de comprarla.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 17),
                            ),
                          ),
                        for (final p in Prenda.values)
                          if (progreso.ropa.contains(p)) _prenda(p),
                      ],
                    ),
                    ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        const _Titulo('Monedas'),
                        _objeto(
                          spriteMoneda,
                          'Monedas',
                          progreso.monedas,
                          'Para comprar en la tienda',
                          'Están en los arbustos y rincones',
                        ),
                        const _Titulo('Frutas y comidas'),
                        for (final o in Objeto.values)
                          _objeto(
                            o.sprite,
                            '${o.nombre}: ${o.poder.toLowerCase()}',
                            progreso.inventario[o] ?? 0,
                            _frase(o.efecto),
                            'Búscalo en los refugios',
                          ),
                        const _Titulo('Objetos especiales'),
                        for (final e in Especial.values)
                          _objeto(
                            e.sprite,
                            '${e.nombre}: ${e.poder.toLowerCase()}',
                            progreso.especiales[e] ?? 0,
                            'Para ${progreso.nombreDe(e.heroe)}: ${e.efecto}',
                            'Búscalo en los refugios o en la tienda',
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
    );
  }

  static String _frase(String s) => s[0].toUpperCase() + s.substring(1);

  Widget _prenda(Prenda p) {
    final puesta = _estado.progreso.ropaDe(_estado.heroe).contains(p);
    return Articulo(
      sprite: p.sprite,
      nombre: p.nombre,
      detalle: puesta ? 'Puesto. Toca para quitar' : 'Toca para poner',
      marcado: puesta,
      lateral: Icon(puesta ? Icons.check_circle : Icons.checkroom, size: 30),
      onTap: () => ponerOQuitar(_estado, p),
    );
  }

  /// Al tocarlo se lee en voz alta (o en subtítulos) para qué sirve.
  Widget _objeto(
    String sprite,
    String nombre,
    int cantidad,
    String uso,
    String donde,
  ) {
    final detalle = cantidad == 0 ? '$uso. $donde.' : '$uso.';
    return Articulo(
      sprite: sprite,
      nombre: nombre,
      detalle: detalle,
      marcado: false,
      apagado: cantidad == 0,
      lateral: Text(
        'x$cantidad',
        semanticsLabel: 'Tienes $cantidad',
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
      ),
      onTap: () {
        _estado.guia.tocar(Efecto.objeto);
        _estado.guia.decir('$nombre. Tienes $cantidad. $detalle');
      },
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
    child: Semantics(
      header: true,
      child: Text(
        texto,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
      ),
    ),
  );
}
