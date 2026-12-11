import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Palet Satima: hijau zamrud khas sawah & pura, aksen emas, dan warna ceria untuk ikon layanan.
abstract final class Warna {
  static const zamrudTua = Color(0xFF064E3B);
  static const zamrud = Color(0xFF0B7A5E);
  static const zamrudMuda = Color(0xFF14B88A);
  static const mint = Color(0xFFD9F6EC);
  static const emas = Color(0xFFF4B740);
  static const emasMuda = Color(0xFFFFF1D1);
  static const koral = Color(0xFFFF6B5B);
  static const langit = Color(0xFF3B82F6);
  static const ungu = Color(0xFF7C5CFC);
  static const merahMuda = Color(0xFFEC4899);
  static const oranye = Color(0xFFF97316);
  static const tosca = Color(0xFF06B6D4);

  static const latar = Color(0xFFF4F7F5);
  static const permukaan = Colors.white;
  static const teks = Color(0xFF0F231C);
  static const teksRedup = Color(0xFF5D6F68);
  static const garis = Color(0xFFE3EAE6);

  static const gradienUtama = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [zamrudTua, zamrud, Color(0xFF12A07C)],
  );

  static const gradienEmas = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFC857), Color(0xFFF59E0B)],
  );
}

abstract final class Ukuran {
  static const radius = 20.0;
  static const radiusKecil = 14.0;
  static const jarak = 20.0;
}

/// Bayangan lembut untuk kartu: terasa "melayang" tanpa garis keras.
List<BoxShadow> bayanganLembut([Color warna = Warna.zamrudTua]) => [
  BoxShadow(color: warna.withValues(alpha: 0.08), blurRadius: 24, offset: const Offset(0, 10)),
  BoxShadow(color: warna.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2)),
];

ThemeData buatTema() {
  final skema = ColorScheme.fromSeed(
    seedColor: Warna.zamrud,
    primary: Warna.zamrud,
    secondary: Warna.emas,
    surface: Warna.permukaan,
    error: Warna.koral,
  );
  final dasar = ThemeData(useMaterial3: true, colorScheme: skema, fontFamily: 'Jakarta');
  final teks = dasar.textTheme.apply(bodyColor: Warna.teks, displayColor: Warna.teks);

  return dasar.copyWith(
    scaffoldBackgroundColor: Warna.latar,
    textTheme: teks.copyWith(
      headlineMedium: teks.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: teks.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleLarge: teks.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: teks.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: teks.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: teks.bodyMedium?.copyWith(height: 1.45),
      labelLarge: teks.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Warna.teks,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(fontFamily: 'Jakarta', fontSize: 20, fontWeight: FontWeight.w800, color: Warna.teks),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF1F5F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Ukuran.radiusKecil), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
        borderSide: const BorderSide(color: Warna.zamrud, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Ukuran.radiusKecil),
        borderSide: const BorderSide(color: Warna.koral, width: 1.2),
      ),
      labelStyle: const TextStyle(color: Warna.teksRedup, fontWeight: FontWeight.w500),
      floatingLabelStyle: const TextStyle(color: Warna.zamrud, fontWeight: FontWeight.w700),
      prefixIconColor: Warna.teksRedup,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: Warna.zamrud,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: Warna.zamrud,
        side: const BorderSide(color: Warna.garis, width: 1.4),
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Warna.zamrud,
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Warna.teks,
      contentTextStyle: const TextStyle(fontFamily: 'Jakarta', color: Colors.white, fontWeight: FontWeight.w500),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Ukuran.radiusKecil)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Warna.mint,
      elevation: 0,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Jakarta',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: s.contains(WidgetState.selected) ? Warna.zamrud : Warna.teksRedup,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? Warna.zamrud : Warna.teksRedup),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}
