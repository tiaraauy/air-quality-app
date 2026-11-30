import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Pusat semua token desain: warna, radius, spacing, dan text style.
/// Widget lain cukup memanggil `AppTheme.xxx` supaya tampilan konsisten.
class AppTheme {
  AppTheme._();

  // ---------- Warna dasar (navy + putih lembut) ----------
  static const Color navyDark = Color(0xFF0A1128);
  static const Color navyLight = Color(0xFF1B2A5C);
  static const Color textPrimary = Color(0xFFF5F7FF);
  static const Color textSecondary = Color(0xFFB4BEDC);
  static const Color textMuted = Color(0xFF7D89AD);

  // ---------- Aksen ----------
  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color accentCyan = Color(0xFF22D3EE);

  // ---------- Warna kategori AQI (disesuaikan agar serasi di atas navy) ----------
  static const Color aqiGood = Color(0xFF34D399); // hijau
  static const Color aqiModerate = Color(0xFFFACC15); // kuning
  static const Color aqiSensitive = Color(0xFFFB923C); // oranye
  static const Color aqiUnhealthy = Color(0xFFF87171); // merah
  static const Color aqiVeryUnhealthy = Color(0xFFC084FC); // ungu
  static const Color aqiHazardous = Color(0xFFBE123C); // marun

  // ---------- Kaca (glassmorphism) ----------
  static const double glassBlur = 20;
  static const double glassFillOpacity = 0.10;
  static const double glassBorderOpacity = 0.20;

  // ---------- Radius & spacing ----------
  static const double radiusL = 28;
  static const double radiusM = 24;
  static const double radiusS = 18;
  static const double spacing = 16;

  /// Gradient latar belakang navy (atas-kiri -> bawah-kanan).
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyDark, navyLight],
  );

  /// Glow lembut untuk elemen aksen (tombol, kartu AQI, dsb).
  static List<BoxShadow> glow(Color color, {double strength = 1}) => [
    BoxShadow(
      color: color.withValues(alpha: 0.35 * strength),
      blurRadius: 32,
      spreadRadius: -4,
    ),
  ];

  // ---------- Text style ----------
  static TextStyle get aqiNumber => GoogleFonts.poppins(
    fontSize: 96,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -3,
    color: textPrimary,
  );

  static TextStyle get title => GoogleFonts.poppins(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get subtitle => GoogleFonts.poppins(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: textSecondary,
  );

  static TextStyle get body =>
      GoogleFonts.poppins(fontSize: 14, height: 1.5, color: textSecondary);

  static TextStyle get caption =>
      GoogleFonts.poppins(fontSize: 12, letterSpacing: 0.3, color: textMuted);

  /// ThemeData global untuk MaterialApp.
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      // Catatan: google_fonts v9 memakai TextTheme dari paket `material_ui`
      // yang tipenya berbeda dengan Flutter, jadi poppinsTextTheme() tidak
      // bisa dipakai. Cukup set fontFamily global ke Poppins.
      fontFamily: GoogleFonts.poppins().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accentBlue,
        brightness: Brightness.dark,
        primary: accentBlue,
        secondary: accentCyan,
        surface: navyDark,
      ),
      scaffoldBackgroundColor: navyDark,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accentCyan,
      ),
    );
  }
}
