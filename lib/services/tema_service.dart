import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pilihan tema (terang / gelap / ikuti sistem).
class TemaService extends ChangeNotifier {
  TemaService._();
  static final TemaService instance = TemaService._();

  static const _kunci = 'tema_mode';

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  /// Tab yang sedang dibuka. Disimpan di sini supaya saat tema diganti
  /// (seluruh tampilan dibangun ulang) pengguna tidak kembali ke Dashboard.
  int tabAktif = 0;

  Future<void> muat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      switch (prefs.getString(_kunci)) {
        case 'light':
          _mode = ThemeMode.light;
        case 'dark':
          _mode = ThemeMode.dark;
        default:
          _mode = ThemeMode.system;
      }
    } catch (_) {
      _mode = ThemeMode.system;
    }
  }

  Future<void> ubah(ThemeMode baru) async {
    if (baru == _mode) return;
    _mode = baru;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kunci,
        baru == ThemeMode.light
            ? 'light'
            : baru == ThemeMode.dark
                ? 'dark'
                : 'system',
      );
    } catch (_) {}
  }
}
