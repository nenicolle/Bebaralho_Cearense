import 'package:material_ui/material_ui.dart';

/// Cores da página principal, compartilhadas por todas as telas e modais.
abstract final class PaletaAplicativo {
  static const fundo = Color(0xFFC5D1D9);
  static const cabecalho = Color(0xFFA2B4C0);
  static const superficie = Color(0xFFD4DBE0);
  static const destaque = Color(0xFF173158);
  static const texto = Color(0xFF333333);
  static const branco = Colors.white;
  static const sombra = Color(0x33173158);
}

class AppTheme {
  static const tamanhoTituloCabecalho = 17.0;

  static ThemeData get lightTheme {
    final esquema = ColorScheme.fromSeed(
      seedColor: PaletaAplicativo.destaque,
      brightness: Brightness.light,
    ).copyWith(
      primary: PaletaAplicativo.destaque,
      onPrimary: PaletaAplicativo.branco,
      primaryContainer: PaletaAplicativo.cabecalho,
      onPrimaryContainer: PaletaAplicativo.destaque,
      secondary: PaletaAplicativo.cabecalho,
      onSecondary: PaletaAplicativo.destaque,
      secondaryContainer: PaletaAplicativo.superficie,
      onSecondaryContainer: PaletaAplicativo.destaque,
      tertiary: PaletaAplicativo.destaque,
      onTertiary: PaletaAplicativo.branco,
      surface: PaletaAplicativo.branco,
      onSurface: PaletaAplicativo.texto,
      onSurfaceVariant: PaletaAplicativo.texto,
      surfaceContainerLowest: PaletaAplicativo.branco,
      surfaceContainerLow: PaletaAplicativo.branco,
      surfaceContainer: PaletaAplicativo.superficie,
      surfaceContainerHigh: PaletaAplicativo.superficie,
      surfaceContainerHighest: PaletaAplicativo.superficie,
      outline: PaletaAplicativo.cabecalho,
      outlineVariant: PaletaAplicativo.cabecalho,
      surfaceTint: Colors.transparent,
    );
    return ThemeData(
      colorScheme: esquema,
      useMaterial3: true,
      scaffoldBackgroundColor: PaletaAplicativo.fundo,
      appBarTheme: const AppBarTheme(
        titleTextStyle: TextStyle(
          fontSize: tamanhoTituloCabecalho,
          color: PaletaAplicativo.destaque,
        ),
        backgroundColor: PaletaAplicativo.cabecalho,
        foregroundColor: PaletaAplicativo.destaque,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: PaletaAplicativo.branco,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: PaletaAplicativo.branco,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PaletaAplicativo.branco,
        modalBackgroundColor: PaletaAplicativo.branco,
        surfaceTintColor: Colors.transparent,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: PaletaAplicativo.branco,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PaletaAplicativo.superficie,
          foregroundColor: PaletaAplicativo.destaque,
          shadowColor: PaletaAplicativo.sombra,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: PaletaAplicativo.destaque),
      ),
    );
  }
}
