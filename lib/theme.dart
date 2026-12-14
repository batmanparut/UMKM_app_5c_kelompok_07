import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Satu set warna lengkap (untuk satu mode).
class _Palet {
  final Color background;
  final Color card;
  final Color field;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color accent; // warna primer
  final Color onAccent; // teks di atas warna primer
  final Color kolam; // latar kartu saldo / halaman masuk
  final Color air; // warna air di dalam kolam
  final Color income;
  final Color expense;
  final Color yellow;
  final Color soft; // warna lembut untuk chip / tombol + / item aktif
  final Color onSoft; // teks di atas [soft]
  final List<Color> kategori;

  const _Palet({
    required this.background,
    required this.card,
    required this.field,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.onAccent,
    required this.kolam,
    required this.air,
    required this.income,
    required this.expense,
    required this.yellow,
    required this.soft,
    required this.onSoft,
    required this.kategori,
  });
}

/// "Alir", mode gelap: laut malam dengan aksen lime.
const _paletGelap = _Palet(
  background: Color(0xFF080B1A),
  card: Color(0xFF12172E),
  field: Color(0xFF1A2040),
  border: Color(0xFF252C52),
  text: Color(0xFFF1F3FF),
  textMuted: Color(0xFFA5ACD0),
  textFaint: Color(0xFF7A82AA),
  accent: Color(0xFFCCF54A),
  onAccent: Color(0xFF0B1030),
  kolam: Color(0xFF1C2680),
  air: Color(0xFF3445C8),
  income: Color(0xFF4FE3B0),
  expense: Color(0xFFFF8A7A),
  yellow: Color(0xFFFFCB57),
  soft: Color(0xFFCCF54A),
  onSoft: Color(0xFF0B1030),
  kategori: [
    Color(0xFF7C8CFF),
    Color(0xFFCCF54A),
    Color(0xFFFF8A7A),
    Color(0xFF4FE3B0),
    Color(0xFFFFCB57),
    Color(0xFF5CD0FF),
    Color(0xFFD69CFF),
    Color(0xFFA5ACD0),
  ],
);

/// "Alir", mode terang: palet "Tenang" (teal tua + sage di atas krem hangat).
/// Sengaja kalem: satu warna utama, warna uang masuk/keluar diredam, dan
/// warna kategori serumpun.
const _paletTerang = _Palet(
  background: Color(0xFFF5F4EF),
  card: Color(0xFFFFFFFF),
  field: Color(0xFFECEBE4),
  border: Color(0xFFE1DFD6),
  text: Color(0xFF1E2A2E),
  textMuted: Color(0xFF5B6769),
  textFaint: Color(0xFF838D8F),
  accent: Color(0xFF2F6F73),
  onAccent: Color(0xFFFFFFFF),
  kolam: Color(0xFF2C5E64),
  air: Color(0xFF3E7E84),
  income: Color(0xFF287552),
  expense: Color(0xFFAD4A3A),
  yellow: Color(0xFF8F6420),
  soft: Color(0xFFDCE8D5),
  onSoft: Color(0xFF1E2A2E),
  kategori: [
    Color(0xFF2F6F73),
    Color(0xFF8FAE8B),
    Color(0xFFD9A66B),
    Color(0xFFB4503F),
    Color(0xFF7B8FA8),
    Color(0xFFA68DAD),
    Color(0xFFC2B280),
    Color(0xFF6B7677),
  ],
);

/// Warna aplikasi. Nilainya mengikuti mode yang sedang aktif
/// (diatur oleh [AppColors.gunakan] di main.dart).
class AppColors {
  AppColors._();

  static _Palet _p = _paletGelap;
  static bool _terang = false;

  static bool get terang => _terang;

  static void gunakan({required bool terang}) {
    _terang = terang;
    _p = terang ? _paletTerang : _paletGelap;
  }

  // Permukaan
  static Color get background => _p.background;
  static Color get card => _p.card;
  static Color get field => _p.field;
  static Color get border => _p.border;

  // Teks
  static Color get text => _p.text;
  static Color get textMuted => _p.textMuted;
  static Color get textFaint => _p.textFaint;

  // Merek & aksen
  static Color get accent => _p.accent;
  static Color get onAccent => _p.onAccent;
  static Color get kolam => _p.kolam;
  static Color get air => _p.air;

  /// Warna merek: sama di kedua mode.
  static const Color biru = Color(0xFF2436D9);
  static const Color lime = Color(0xFFCCF54A);
  static const Color tinta = Color(0xFF0B1030);

  /// Nama lama (dipakai di beberapa file) -> warna primer.
  static Color get indigo => _p.accent;

  // Semantik transaksi
  static Color get income => _p.income;
  static Color get expense => _p.expense;
  static Color get yellow => _p.yellow;

  /// Warna lembut: lime di mode gelap, sage di mode terang.
  static Color get soft => _p.soft;
  static Color get onSoft => _p.onSoft;
  static Color get blue => _p.accent;

  static List<Color> get kategori => _p.kategori;

  /// Warna teks yang terbaca di atas [latar] (gelap atau putih).
  static Color teksDi(Color latar) =>
      ThemeData.estimateBrightnessForColor(latar) == Brightness.dark
          ? Colors.white
          : tinta;
}

class AppTheme {
  AppTheme._();

  /// Gaya bilah status & navigasi sistem sesuai mode.
  static SystemUiOverlayStyle get overlay {
    final ikon = AppColors.terang ? Brightness.dark : Brightness.light;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: ikon,
      statusBarBrightness: AppColors.terang ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarDividerColor: AppColors.background,
      systemNavigationBarIconBrightness: ikon,
    );
  }

  /// Keluarga font Sora tebal; terisi saat [bangun] dipanggil.
  static String? keluargaJudul;

  /// Gaya untuk judul dan angka besar.
  static TextStyle judul(
          {double? fontSize,
          Color? color,
          double? letterSpacing,
          double? height}) =>
      TextStyle(
        fontFamily: keluargaJudul,
        fontWeight: FontWeight.w700,
        fontSize: fontSize,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  /// Membangun tema dari warna yang sedang aktif di [AppColors].
  static ThemeData bangun() {
    keluargaJudul = GoogleFonts.sora(fontWeight: FontWeight.w700).fontFamily;
    final dasar =
        AppColors.terang ? const ColorScheme.light() : const ColorScheme.dark();
    final scheme = dasar.copyWith(
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      secondary: AppColors.accent,
      error: AppColors.expense,
      surface: AppColors.card,
      onSurface: AppColors.text,
      surfaceContainer: AppColors.card,
      surfaceContainerHigh: AppColors.card,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);

    return base.copyWith(
      textTheme: GoogleFonts.soraTextTheme(base.textTheme
          .apply(bodyColor: AppColors.text, displayColor: AppColors.text)),
      scaffoldBackgroundColor: AppColors.background,
      dividerTheme: DividerThemeData(color: AppColors.border),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.card,
        textStyle: TextStyle(color: AppColors.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          textStyle: judul(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        side: BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(color: AppColors.text),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? AppColors.accent
                  : Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? AppColors.onAccent
                  : AppColors.textMuted),
          side: WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
        ),
      ),
    );
  }

  /// Dekorasi input standar.
  static InputDecoration input(String label,
      {IconData? icon, String? hint, Widget? suffix, String? prefixText}) {
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, size: 20),
      prefixText: prefixText,
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.field,
      labelStyle: TextStyle(color: AppColors.textMuted),
      border: b(Colors.transparent),
      enabledBorder: b(Colors.transparent),
      focusedBorder: b(AppColors.accent, 2),
      errorBorder: b(AppColors.expense),
      focusedErrorBorder: b(AppColors.expense, 2),
    );
  }
}
