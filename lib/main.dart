import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'estado/app_estado.dart';
import 'pantallas/escucha_sala.dart';
import 'pantallas/pantalla_accesibilidad.dart';
import 'servicios/firebase_opciones.dart';
import 'servicios/guia_service.dart';
import 'servicios/sala_firestore_service.dart';
import 'servicios/sala_service.dart';
import 'tema/app_tema.dart';
import 'tema/movil.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // En web Flutter no publica el árbol de accesibilidad hasta que se lo piden.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();

  final firebase = opcionesFirebase;
  final estado = AppEstado(
    guia: GuiaService(),
    salas: SalaLocalService(),
    salasEnLinea: firebase == null ? null : SalaFirestoreService(firebase),
  );
  await estado.cargar();
  runApp(HeisApp(estado: estado));
}

class HeisApp extends StatelessWidget {
  const HeisApp({super.key, required this.estado});

  final AppEstado estado;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      estado: estado,
      child: ListenableBuilder(
        listenable: estado,
        builder: (context, _) => MaterialApp(
          title: 'Heis: aventura por Ecuador',
          debugShowCheckedModeBanner: false,
          // Para que TalkBack anuncie «Atrás» y no «Back».
          locale: const Locale('es'),
          supportedLocales: const [Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTema.para(estado.modo),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            // En web esta bandera se activa siempre junto con la semántica, así
            // que solo es fiable en Android (TalkBack).
            estado.guia.lectorPantalla = !kIsWeb && media.accessibleNavigation;
            final movil = esMovil(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: movil ? letraMovil(media.textScaler) : null,
                disableAnimations:
                    media.disableAnimations || estado.modo.sinAnimaciones,
              ),
              child: movil
                  ? Theme(
                      data: AppTema.paraMovil(
                        Theme.of(context),
                        apaisado: esApaisado(context),
                      ),
                      child: child!,
                    )
                  : child!,
            );
          },
          home: const EscuchaSala(child: PantallaAccesibilidad()),
        ),
      ),
    );
  }
}
