import 'package:flutter/material.dart';

/// Palette presa dalle illustrazioni (crema, inchiostro, verde del grembiule, pesca).
/// Per cambiare l'aspetto di tutta l'app basta modificare questi valori.
class AppColors {
  static const crema = Color(0xFFFDEEE8);
  static const cremaChiaro = Color(0xFFFFFAF7); // card e campi
  static const strisce = Color(0xFFF3DDD5); // strisce dello sfondo
  static const inchiostro = Color(0xFF1E241F); // testi e pulsanti
  static const oliva = Color(0xFF6F7A5C); // accento verde
  static const pesca = Color(0xFFF7C59F); // accento caldo
  static const linea = Color(0xFFE6D2C9); // bordi leggeri
  static const testoSecondario = Color(0xFF6B6B63);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.oliva,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.inchiostro,
      onPrimary: AppColors.crema,
      secondary: AppColors.oliva,
      surface: AppColors.cremaChiaro,
      onSurface: AppColors.inchiostro,
    );

    OutlineInputBorder bordo(Color colore, [double spessore = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colore, width: spessore),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.crema,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.inchiostro,
        titleTextStyle: TextStyle(
          color: AppColors.inchiostro,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.cremaChiaro,
        labelStyle: const TextStyle(color: AppColors.testoSecondario),
        prefixIconColor: AppColors.oliva,
        border: bordo(AppColors.linea),
        enabledBorder: bordo(AppColors.linea),
        focusedBorder: bordo(AppColors.inchiostro, 2),
        errorBorder: bordo(Colors.redAccent),
        focusedErrorBorder: bordo(Colors.redAccent, 2),
      ),
    );
  }

  /// Aspetto comune delle card (servizi, riepiloghi, calendario).
  static BoxDecoration card({bool selected = false}) => BoxDecoration(
        color: selected ? const Color(0xFFEDF0E2) : AppColors.cremaChiaro,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.inchiostro : AppColors.linea,
          width: selected ? 2 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(30, 36, 31, 0.06),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      );
}
