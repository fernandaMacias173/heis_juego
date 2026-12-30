import 'package:material_ui/material_ui.dart';

import '../modelos/modo_acceso.dart';

/// Paleta tomada de la ilustración de Doki y Violeta (menta, violeta y
/// turquesa) y una versión de alto contraste en azul y amarillo.
abstract final class AppTema {
  static const _claro = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF5E1A78),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFF0D9FA),
    onPrimaryContainer: Color(0xFF35094A),
    secondary: Color(0xFF00606E),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFB5EEF7),
    onSecondaryContainer: Color(0xFF00363F),
    error: Color(0xFFA3161B),
    onError: Colors.white,
    surface: Color(0xFFD9FBEC),
    onSurface: Color(0xFF231530),
    onSurfaceVariant: Color(0xFF4A3B57),
    surfaceContainer: Colors.white,
    outline: Color(0xFF6D5B7B),
  );

  static const _contraste = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFFD93B),
    onPrimary: Color(0xFF0B1026),
    primaryContainer: Color(0xFF26356E),
    onPrimaryContainer: Colors.white,
    secondary: Color(0xFF9CC9FF),
    onSecondary: Color(0xFF0B1026),
    secondaryContainer: Color(0xFF1B2A5E),
    onSecondaryContainer: Colors.white,
    error: Color(0xFFFFB4A8),
    onError: Color(0xFF3B0907),
    surface: Color(0xFF0B1026),
    onSurface: Colors.white,
    onSurfaceVariant: Color(0xFFD6E0FF),
    surfaceContainer: Color(0xFF141D42),
    outline: Color(0xFF9CC9FF),
  );

  /// Íconos y botones más grandes para teléfonos. Acostados hay poco alto.
  static ThemeData paraMovil(ThemeData tema, {required bool apaisado}) {
    final colores = tema.colorScheme;
    final boton = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(64, apaisado ? 52 : 60)),
      iconSize: const WidgetStatePropertyAll(26),
    );
    final iconos = IconThemeData(size: 28, color: colores.onSurface);
    return tema.copyWith(
      iconTheme: tema.iconTheme.copyWith(size: 28),
      appBarTheme: tema.appBarTheme.copyWith(
        iconTheme: iconos,
        actionsIconTheme: iconos,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: boton.merge(tema.filledButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: boton.merge(tema.outlinedButtonTheme.style),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(64, 48))),
      ),
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.square(48)),
          iconSize: WidgetStatePropertyAll(28),
        ),
      ),
    );
  }

  static ThemeData para(ModoAcceso modo) {
    final colores = modo.altoContraste ? _contraste : _claro;
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    // Botones altos: fáciles de tocar para manos pequeñas o con temblor.
    const alto = Size(64, 60);
    const letra = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);
    return ThemeData(
      colorScheme: colores,
      scaffoldBackgroundColor: colores.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colores.surface,
        foregroundColor: colores.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: alto,
          shape: forma,
          textStyle: letra,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: alto,
          shape: forma,
          textStyle: letra,
          side: BorderSide(color: colores.primary, width: 2),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colores.surfaceContainer,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
