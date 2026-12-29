import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../juego/catalogo.dart';
import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../modelos/tienda.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/vivo.dart';

/// Librito de campo. Todo sale de los mismos datos que usa el motor, así que
/// nunca contradice al juego. Tocar una ficha la lee en voz alta.
class PantallaGuia extends StatefulWidget {
  const PantallaGuia({super.key, this.animal});

  /// Animal de la zona actual: abre en Fauna con su ficha primero.
  final Animal? animal;

  @override
  State<PantallaGuia> createState() => _PantallaGuiaState();
}

class _PantallaGuiaState extends State<PantallaGuia> {
  Animal? get animal => widget.animal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScope.leer(context).guia.decir(
        'Guía de campo. Tiene cuatro pestañas: héroes, fauna, frutas y '
        'objetos, y el Gavilán Gris. Toca una ficha para escucharla.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final fauna = [
      ?animal,
      for (final a in Animal.values)
        if (a != animal) a,
    ];
    return DefaultTabController(
      length: 4,
      initialIndex: animal == null ? 0 : 1,
      child: PantallaBase(
        titulo: 'Guía de campo',
        child: Column(
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.center,
              labelPadding: EdgeInsets.symmetric(horizontal: 7),
              labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              tabs: [
                Tab(icon: Icon(Icons.pets), text: 'Héroes'),
                Tab(icon: Icon(Icons.forest), text: 'Fauna'),
                Tab(icon: Icon(Icons.backpack), text: 'Frutas y objetos'),
                Tab(icon: Icon(Icons.visibility), text: 'El Gavilán Gris'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _lista([
                    for (final h in Heroe.values)
                      _Ficha(
                        sprite: h.sprite,
                        titulo: h.nombre,
                        texto: h.historia,
                        datos: [
                          _Dato(Icons.auto_awesome, h.habilidad, h.efecto),
                          if (Especial.de(h) case final e)
                            _Dato(
                              Icons.star,
                              '${e.nombre}: ${e.poder.toLowerCase()}',
                              '${e.efecto[0].toUpperCase()}'
                                  '${e.efecto.substring(1)}',
                              sprite: e.sprite,
                            ),
                          if (h.visionAnimal)
                            const _Dato(
                              Icons.dark_mode,
                              'Visión animal',
                              'Ve toda la cueva',
                            ),
                        ],
                      ),
                  ]),
                  _lista([
                    const _Ficha(
                      icono: Icons.grass,
                      titulo: 'Cómo pasar sin que te vean',
                      texto:
                          'Los animales miran en línea recta. Si uno te ve, '
                          'aparece un triángulo con ! y te sigue. Ponte detrás '
                          'de una roca o entra en un arbusto antes de que te '
                          'alcance: saldrá un círculo con ? y perderá tu '
                          'rastro.',
                    ),
                    for (final a in fauna) _fichaAnimal(a),
                  ]),
                  _lista([
                    for (final o in Objeto.values) _fichaObjeto(o),
                    const _Ficha(
                      sprite: spriteMoneda,
                      titulo: 'Moneditas',
                      texto:
                          'Hay de 1 a 3 en cada refugio, casi siempre en '
                          'arbustos y rincones. Se gastan en la tienda.',
                    ),
                    const _Ficha(
                      sprite: Sprites.huevo,
                      titulo: 'Huevos y pollitos',
                      texto:
                          'Hay 3 en cada refugio. Cada uno da una estrella y 2 '
                          'de maná. Con uno se abre la puerta.',
                    ),
                    const _Ficha(
                      icono: Icons.flash_on,
                      titulo: 'Atacar con maná',
                      texto:
                          'Gasta 2 de maná y marea a cualquier animal que esté '
                          'a dos pasos.',
                    ),
                  ]),
                  _lista(const [
                    _Ficha(
                      sprite: Sprites.gavilan,
                      titulo: 'El Gavilán Gris',
                      texto:
                          'Colecciona piedritas brillantes. No es malo ni '
                          'tiene ayudantes: solo es muy, muy despistado.',
                      datos: [
                        _Dato(
                          Icons.palette,
                          'Es daltónico',
                          'Confunde los huevos y pollitos con piedritas',
                        ),
                        _Dato(
                          Icons.psychology_alt,
                          'Mala memoria',
                          'Olvida dónde guarda su colección',
                        ),
                        _Dato(
                          Icons.favorite,
                          'Buen corazón',
                          'Jamás les haría daño',
                        ),
                      ],
                    ),
                    _Ficha(
                      icono: Icons.category,
                      titulo: '¿Qué es el daltonismo?',
                      texto:
                          'Es ver algunos colores de otra manera. Por eso en '
                          'este juego las pistas también tienen formas: así '
                          'nadie depende solo del color.',
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _lista(List<Widget> fichas) => ListView.separated(
    padding: const EdgeInsets.all(14),
    itemCount: fichas.length,
    separatorBuilder: (_, _) => const SizedBox(height: 10),
    itemBuilder: (_, i) => fichas[i],
  );

  Widget _fichaAnimal(Animal a) {
    final zona = zonas.firstWhere((z) => z.animal == a);
    return _Ficha(
      sprite: a.sprite,
      titulo: a.nombreInicial,
      texto:
          '${zona.nombre}, ${zona.region.nombre}. '
          '${a.motivo[0].toUpperCase()}${a.motivo.substring(1)}.',
      destacada: a == animal,
      datos: [
        _Dato(
          Icons.thumb_up,
          'Súper efectivo: ${a.debilidad.nombre} '
          '(${a.debilidad.poder.toLowerCase()})',
          a.porQueDebil,
          sprite: a.debilidad.sprite,
        ),
        _Dato(
          Icons.block,
          'No le afecta: ${a.inmune.nombre} '
          '(${a.inmune.poder.toLowerCase()})',
          a.porQueInmune,
          sprite: a.inmune.sprite,
        ),
      ],
    );
  }

  Widget _fichaObjeto(Objeto o) {
    String nombres(bool Function(Animal) filtro) =>
        Animal.values.where(filtro).map((a) => a.nombre).join(', ');
    return _Ficha(
      sprite: o.sprite,
      titulo: '${o.nombre}: ${o.poder.toLowerCase()}',
      texto: '${o.efecto[0].toUpperCase()}${o.efecto.substring(1)}.',
      datos: [
        _Dato(
          Icons.thumb_up,
          'Súper efectivo con',
          nombres((a) => a.debilidad == o),
        ),
        _Dato(Icons.block, 'No le afecta a', nombres((a) => a.inmune == o)),
      ],
    );
  }
}

class _Dato {
  const _Dato(this.icono, this.titulo, this.texto, {this.sprite});

  final IconData icono;
  final String titulo;
  final String texto;
  final String? sprite;
}

class _Ficha extends StatelessWidget {
  const _Ficha({
    required this.titulo,
    required this.texto,
    this.sprite,
    this.icono,
    this.datos = const [],
    this.destacada = false,
  });

  final String titulo;
  final String texto;
  final String? sprite;
  final IconData? icono;
  final List<_Dato> datos;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final ruta = sprite;
    return MergeSemantics(
      child: Material(
        color: colores.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: destacada ? colores.primary : colores.outline,
            width: destacada ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => AppScope.leer(context).guia.decir(
            [
              '$titulo.',
              texto,
              for (final d in datos) '${d.titulo}: ${d.texto}',
            ].join(' '),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    if (ruta != null)
                      SpriteVivo(ruta, lado: 68)
                    else
                      Icon(icono, size: 52, color: colores.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(texto, style: const TextStyle(fontSize: 15)),
                        ],
                      ),
                    ),
                  ],
                ),
                for (final d in datos)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(d.icono, color: colores.primary),
                        const SizedBox(width: 10),
                        if (d.sprite != null) ...[
                          PixelSprite(d.sprite!, lado: 32),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.titulo,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                d.texto,
                                style: TextStyle(
                                  color: colores.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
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
}
