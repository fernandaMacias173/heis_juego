import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/tienda.dart';
import '../servicios/sonido.dart';
import '../widgets/heroe_vestido.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/tocable.dart';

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

  void _tocarPrenda(Prenda p) {
    if (_estado.progreso.ropa.contains(p)) {
      _estado.vestir(p);
      final puesta = _estado.progreso.ropaDe(_estado.heroe).contains(p);
      _estado.guia.tocar(Efecto.hojas);
      _estado.guia.vibrar(1);
      _estado.guia.decir('${p.nombre}: ${puesta ? 'puesto' : 'guardado'}.');
      return;
    }
    _anunciar(
      _estado.comprarPrenda(p),
      '¡Qué bien le queda a $_miNombre! ${p.nombre}.',
      p.precio,
    );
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
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 4),
                child: Row(
                  children: [
                    Tocable(
                      etiqueta: 'Saludar a $_miNombre',
                      onTap: () {
                        estado.guia.tocar(Efecto.objeto);
                        estado.guia.decir('${heroe.grito} Soy $_miNombre.');
                      },
                      child: HeroeVestido(heroe, lado: 96),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _miNombre,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _Precio(estado.progreso.monedas, grande: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const TabBar(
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
              Expanded(
                child: TabBarView(
                  children: [
                    ListView(
                      padding: const EdgeInsets.all(12),
                      children: [for (final p in Prenda.values) _prenda(p)],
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
    );
  }

  Widget _prenda(Prenda p) {
    final mia = _estado.progreso.ropa.contains(p);
    final puesta = _estado.progreso.ropaDe(_estado.heroe).contains(p);
    return _Articulo(
      sprite: p.sprite,
      nombre: p.nombre,
      detalle: puesta
          ? 'Lo lleva $_miNombre. Toca para quitar'
          : mia
          ? 'Es tuyo. Toca para poner'
          : p.enCabeza
          ? 'Para la cabeza'
          : 'Para el cuello',
      marcado: puesta,
      lateral: mia
          ? Icon(puesta ? Icons.check_circle : Icons.checkroom, size: 30)
          : _Precio(p.precio),
      onTap: () => _tocarPrenda(p),
    );
  }

  Widget _especial(Especial e) {
    final tengo = _estado.progreso.especiales[e] ?? 0;
    return _Articulo(
      sprite: e.sprite,
      nombre: '${e.nombre}: ${e.poder.toLowerCase()}',
      detalle:
          'Para ${_estado.progreso.nombreDe(e.heroe)}: ${e.efecto}. '
          'Tienes $tengo.',
      marcado: e.heroe == _estado.heroe,
      lateral: const _Precio(Especial.precio),
      onTap: () => _anunciar(
        _estado.comprarEspecial(e),
        '¡${e.nombre} en tu bolsa!',
        Especial.precio,
      ),
    );
  }
}

/// Moneda con su cantidad.
class _Precio extends StatelessWidget {
  const _Precio(this.cantidad, {this.grande = false});

  final int cantidad;
  final bool grande;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PixelSprite(spriteMoneda, lado: grande ? 32 : 26),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          '$cantidad',
          semanticsLabel: cantidad == 1 ? '1 moneda' : '$cantidad monedas',
          style: TextStyle(
            fontSize: grande ? 24 : 19,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ],
  );
}

class _Articulo extends StatelessWidget {
  const _Articulo({
    required this.sprite,
    required this.nombre,
    required this.detalle,
    required this.marcado,
    required this.lateral,
    required this.onTap,
  });

  final String sprite;
  final String nombre;
  final String detalle;
  final bool marcado;
  final Widget lateral;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            color: colores.surfaceContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: marcado ? colores.primary : colores.outline,
                width: marcado ? 3 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    PixelSprite(sprite, lado: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombre,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(detalle, style: const TextStyle(fontSize: 15)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    lateral,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
