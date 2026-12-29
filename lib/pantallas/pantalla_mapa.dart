import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../modelos/heroe.dart';
import '../widgets/mapa_ecuador.dart';
import '../widgets/pantalla_base.dart';
import '../widgets/pixel_sprite.dart';
import '../widgets/tarjeta_opcion.dart';
import 'pantalla_busqueda.dart';

/// Pantalla 4. El mapa es ilustrativo; los destinos son botones grandes.
class PantallaMapa extends StatefulWidget {
  const PantallaMapa({super.key});

  @override
  State<PantallaMapa> createState() => _PantallaMapaState();
}

class _PantallaMapaState extends State<PantallaMapa> {
  late final AppEstado _estado = AppScope.leer(context);

  static const _historia =
      'El Gavilán Gris se llevó unos pollitos y huevos porque brillaban muy '
      'bonito, y ya no recuerda dónde los guardó. Empieza por Manabí.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _estado.guia.decir(_historia),
    );
  }

  void _tocar(Region region) {
    if (!region.abierta) {
      _estado.guia.vibrar(1);
      _estado.guia.decir('${region.nombre} estará disponible pronto.');
      return;
    }
    _estado.guia.vibrar(2);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const PantallaBusqueda()));
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return PantallaBase(
      titulo: 'Mapa de Ecuador',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: MapaEcuador(
                contraste: _estado.modo.altoContraste,
                heroe: _estado.heroe.sprite,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              PixelSprite(Sprites.gavilan, lado: 64),
              SizedBox(width: 12),
              Expanded(child: Text(_historia, style: TextStyle(fontSize: 16))),
            ],
          ),
          const SizedBox(height: 16),
          for (final region in Region.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TarjetaOpcion(
                titulo: region.nombre,
                detalle: region.detalle,
                extra: region.abierta ? 'Toca para explorar' : 'Próximamente',
                elegida: false,
                lateral: Icon(
                  region.abierta ? region.icono : Icons.lock,
                  size: 44,
                  color: colores.primary,
                ),
                onTap: () => _tocar(region),
              ),
            ),
        ],
      ),
    );
  }
}
