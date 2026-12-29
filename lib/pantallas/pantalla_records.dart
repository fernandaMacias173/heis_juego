import 'package:material_ui/material_ui.dart';

import '../estado/app_estado.dart';
import '../estado/progreso.dart';
import '../estado/records.dart';
import '../juego/catalogo.dart';
import '../modelos/mundo.dart';
import '../widgets/estrellas.dart';
import '../widgets/pantalla_base.dart';

/// Mejores tiempos y puntuaciones, y tabla de perfiles de este dispositivo.
class PantallaRecords extends StatefulWidget {
  const PantallaRecords({super.key});

  @override
  State<PantallaRecords> createState() => _PantallaRecordsState();
}

class _PantallaRecordsState extends State<PantallaRecords> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final estado = AppScope.leer(context);
      estado.guia.decir(
        'Récords de ${estado.perfil}: '
        '${estado.records.total(estado.perfil)} puntos en total.',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = AppScope.of(context);
    final records = estado.records;
    final yo = estado.perfil;
    final enSala = {...?estado.sala?.jugadores.map((j) => j.nombre)};
    final perfiles = records.perfiles;
    return PantallaBase(
      titulo: 'Récords',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          _titulo('Jugadores en este dispositivo'),
          if (perfiles.isEmpty)
            const Text(
              'Aún no hay marcas. ¡Completa un refugio para poner la primera!',
              style: TextStyle(fontSize: 16),
            ),
          for (final (i, perfil) in perfiles.indexed)
            _fila(
              lateral: '${i + 1}',
              titulo: '$perfil${perfil == yo ? ' (tú)' : ''}',
              detalle: enSala.contains(perfil) ? 'En tu sala' : null,
              valor: '${records.total(perfil)} pts',
              destacada: perfil == yo,
            ),
          _titulo('Logros'),
          for (final l in Logro.values)
            _fila(
              lateral: estado.progreso.logros.contains(l) ? '✓' : '',
              titulo: l.nombre,
              detalle: l.meta,
              valor: estado.progreso.logros.contains(l)
                  ? '¡Listo!'
                  : '+${l.premio} monedas',
              destacada: estado.progreso.logros.contains(l),
            ),
          for (final region in Region.values) ...[
            _titulo(region.nombre),
            for (var n = 0; n < totalNiveles; n++)
              if (zonaDe(n).region == region) _refugio(n, records, yo),
          ],
        ],
      ),
    );
  }

  Widget _refugio(int nivel, Records records, String yo) {
    final marca = records.de(yo, nivel);
    final lider = records.lider(nivel);
    return _fila(
      lateral: '${nivel + 1}',
      titulo: refugioDe(nivel).nombre,
      detalle: lider == null || lider == yo
          ? null
          : 'Líder: $lider, ${records.de(lider, nivel)!.puntos} pts',
      valor: marca == null ? 'Sin marca' : '${marca.puntos} pts',
      tiempo: marca?.reloj,
      estrellas: AppScope.leer(context).progreso.estrellasDe(nivel),
    );
  }

  Widget _titulo(String texto) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        texto,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
      ),
    ),
  );

  Widget _fila({
    required String lateral,
    required String titulo,
    required String valor,
    String? detalle,
    String? tiempo,
    int? estrellas,
    bool destacada = false,
  }) {
    final colores = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: destacada
              ? colores.primaryContainer
              : colores.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: destacada ? colores.primary : colores.outline,
            width: destacada ? 2.5 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                lateral,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: colores.primary,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (detalle != null)
                    Text(
                      detalle,
                      style: TextStyle(color: colores.onSurfaceVariant),
                    ),
                  if (estrellas != null) Estrellas(estrellas, lado: 18),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (tiempo != null)
                  Text(
                    'Tiempo $tiempo',
                    style: TextStyle(color: colores.onSurfaceVariant),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
