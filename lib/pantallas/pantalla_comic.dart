import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import '../modelos/mundo.dart';
import '../servicios/sonido.dart';
import '../tema/movil.dart';
import '../widgets/heroe_vestido.dart';
import '../widgets/paisaje.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/tocable.dart';
import '../widgets/vivo.dart';

/// Final de la aventura en cuatro viñetas. Tocar una la lee en voz alta.
class PantallaComic extends StatefulWidget {
  const PantallaComic({super.key});

  @override
  State<PantallaComic> createState() => _PantallaComicState();
}

/// Un personaje dentro de la viñeta: posición de 0 a 1 y tamaño relativo.
typedef _Figura = (Object quien, double x, double y, double tamano);

class _Vineta {
  const _Vineta(this.region, this.figuras, this.globo, this.texto);

  final Region region;

  /// [Heroe] o la ruta de un sprite, de atrás hacia adelante.
  final List<_Figura> figuras;
  final String globo;
  final String texto;
}

class _PantallaComicState extends State<PantallaComic> {
  late final AppEstado _estado = AppScope.leer(context);
  late final List<_Vineta> _vinetas = _crear();

  List<_Vineta> _crear() {
    String n(Heroe h) => _estado.progreso.nombreDe(h);
    const pollito = Sprites.pollito, huevo = Sprites.huevo;
    return [
      _Vineta(
        Region.amazonia,
        const [
          (Heroe.gallina, .5, .68, .5),
          (pollito, .16, .84, .26),
          (huevo, .32, .87, .22),
          (pollito, .68, .85, .26),
          (huevo, .84, .86, .22),
        ],
        '¡Mis chiquitos!',
        '${n(Heroe.gallina)} contó una y otra vez: ¡estaban todos! Ni un '
            'huevito ni un pollito se quedó atrás.',
      ),
      _Vineta(
        Region.costa,
        const [
          (Heroe.doki, .2, .77, .42),
          (Heroe.violeta, .5, .72, .4),
          (Heroe.gatito, .8, .77, .42),
        ],
        '¡Lo logramos juntos!',
        '${n(Heroe.doki)}, ${n(Heroe.violeta)} y ${n(Heroe.gatito)} '
            'recorrieron todo el Ecuador para ayudar.',
      ),
      _Vineta(
        Region.sierra,
        const [
          (Sprites.gavilan, .27, .74, .5),
          (Heroe.gallina, .74, .76, .46),
          (pollito, .5, .88, .22),
        ],
        'Perdón, de corazón.',
        'El Gavilán Gris bajó la cabeza: «Soy daltónico y muy despistado. '
            'Creí que eran piedritas brillantes. Debí preguntar primero».',
      ),
      _Vineta(
        Region.costa,
        const [
          (Heroe.violeta, .13, .7, .32),
          (Heroe.doki, .32, .74, .34),
          (Heroe.gallina, .52, .74, .36),
          (Sprites.gavilan, .72, .74, .36),
          (Heroe.gatito, .89, .72, .32),
          (pollito, .22, .89, .2),
          (huevo, .42, .9, .18),
          (pollito, .62, .89, .2),
          (huevo, .8, .9, .18),
        ],
        '¡Amigos!',
        '${n(Heroe.gallina)} lo abrazó: «Todos vemos el mundo de forma '
            'distinta». Desde ese día, cuidan juntos el nido. Fin.',
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _estado.guia.tocar(Efecto.victoria);
      _estado.guia.vibrar(4);
      _estado.guia.decir(
        _estado.modo.describePosicion
            ? 'El final de la aventura. '
                  '${_vinetas.map((v) => v.texto).join(' ')}'
            : 'El final de la aventura. Toca una viñeta para escucharla.',
      );
    });
  }

  @override
  Widget build(BuildContext context) => PantallaBase(
    titulo: 'Todos juntos otra vez',
    anchoMaximo: 1000,
    child: Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, espacio) {
              final columnas = espacio.maxWidth >= 700 || esApaisado(context)
                  ? 2
                  : 1;
              final ancho = (espacio.maxWidth - 24) / columnas - 8;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 14,
                  children: [
                    for (final (i, v) in _vinetas.indexed)
                      SizedBox(width: ancho, child: _dibujar(i, v)),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continuar'),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dibujar(int i, _Vineta v) {
    final colores = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: () => _estado.guia.decir('${v.globo} ${v.texto}'),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colores.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colores.onSurface, width: 3),
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: LayoutBuilder(
                    builder: (context, espacio) {
                      final s = espacio.biggest;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: Paisaje(
                              v.region,
                              contraste: _estado.modo.altoContraste,
                            ),
                          ),
                          for (final (k, (quien, x, y, tam))
                              in v.figuras.indexed)
                            Positioned(
                              left: x * s.width - tam * s.height / 2,
                              top: (y - tam / 2) * s.height,
                              child: quien is Heroe
                                  ? HeroeVestido(
                                      quien,
                                      lado: tam * s.height,
                                      fase: k * .21,
                                    )
                                  : SpriteVivo(
                                      quien as String,
                                      lado: tam * s.height,
                                      fase: k * .21,
                                    ),
                            ),
                          Positioned(
                            top: 10,
                            left: 10,
                            right: 10,
                            child: Center(child: Globito(v.globo)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                  child: Text(
                    '${i + 1}. ${v.texto}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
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
