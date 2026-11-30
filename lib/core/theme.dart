import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Pusat semua token desain: warna, radius, bayangan, dan text style.
/// Widget lain cukup memanggil `AppTheme.xxx` supaya tampilan konsisten.
///
/// Gaya: clean & minimalis — latar putih kebiruan, kartu putih membulat
/// dengan bayangan sangat halus, aksen hijau mint, dan maskot "blob" imut.
class AppTheme {
  AppTheme._();

  // ---------- Warna dasar ----------
  static const Color background = Color(0xFFF4F8FA);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF1F5F8); // isi bar, skeleton
  static const Color border = Color(0xFFE6EDF2);

  static const Color textPrimary = Color(0xFF1E2A35);
  static const Color textSecondary = Color(0xFF5D6B78);
  static const Color textMuted = Color(0xFF98A4B0);

  // ---------- Aksen ----------
  static const Color primary = Color(0xFF34B98C); // hijau mint
  static const Color primarySoft = Color(0xFFE3F6EE);
  static const Color sky = Color(0xFF5DBCE8); // biru langit (maskot netral)
  static const Color skySoft = Color(0xFFE4F3FB);

  // ---------- Warna kategori AQI (cukup pekat agar terbaca di atas putih) ----------
  static const Color aqiGood = Color(0xFF3CC48E); // hijau
  static const Color aqiModerate = Color(0xFFF2B630); // kuning
  static const Color aqiSensitive = Color(0xFFF78C4A); // oranye
  static const Color aqiUnhealthy = Color(0xFFEC5D5D); // merah
  static const Color aqiVeryUnhealthy = Color(0xFF9B6CDE); // ungu
  static const Color aqiHazardous = Color(0xFFA3264A); // marun

  /// Versi sangat muda dari [color] untuk latar pastel (chip, badge, kartu).
  static Color tint(Color color, [double amount = 0.14]) =>
      Color.alphaBlend(color.withValues(alpha: amount), surface);

  // ---------- Radius ----------
  static const double radiusL = 28;
  static const double radiusM = 22;
  static const double radiusS = 16;

  /// Bayangan sangat halus agar kartu putih "mengambang" di atas latar.
  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x0F1E2A35), blurRadius: 24, offset: Offset(0, 8)),
  ];

  // ---------- Text style ----------
  // Judul & angka besar: Fraunces (serif lembut, seperti referensi).
  // Teks lain: Nunito (huruf membulat, terasa ramah).
  static TextStyle get aqiNumber => GoogleFonts.fraunces(
    fontSize: 76,
    fontWeight: FontWeight.w600,
    height: 1,
    color: textPrimary,
  );

  static TextStyle get title => GoogleFonts.fraunces(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle get subtitle => GoogleFonts.nunito(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: textPrimary,
  );

  static TextStyle get body =>
      GoogleFonts.nunito(fontSize: 14, height: 1.5, color: textSecondary);

  static TextStyle get caption => GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: textMuted,
  );

  /// ThemeData global untuk MaterialApp.
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      // google_fonts v9: cukup set fontFamily global (lihat catatan lama).
      fontFamily: GoogleFonts.nunito().fontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: sky,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
