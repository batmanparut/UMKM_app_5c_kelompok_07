import '../db/bisnis.dart';
import '../db/database_helper.dart';
import 'auth_service.dart';

/// Menyimpan usaha milik akun yang sedang login.
class BisnisService {
  BisnisService._();
  static final BisnisService instance = BisnisService._();

  Bisnis? _current;
  Bisnis? get current => _current;

  /// Memuat usaha milik akun yang login. Null jika belum membuat usaha.
  Future<Bisnis?> muat() async {
    _current = await DatabaseHelper.instance.ambilBisnis(AuthService.instance.idAdmin);
    return _current;
  }

  /// Membuat usaha baru. Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> buat({
    required String nama,
    required String jenis,
    String slogan = '',
  }) async {
    nama = nama.trim();
    jenis = jenis.trim();
    if (nama.length < 2) return 'Nama usaha minimal 2 huruf.';
    if (jenis.isEmpty) return 'Pilih atau isi jenis usahamu.';
    // Akun ini sudah punya usaha (mis. tersimpan dua kali): pakai yang ada.
    final sudahAda = await DatabaseHelper.instance
        .ambilBisnis(AuthService.instance.idAdmin);
    if (sudahAda != null) {
      _current = sudahAda;
      return null;
    }
    final id = await DatabaseHelper.instance.buatBisnis(
      AuthService.instance.idAdmin,
      nama: nama,
      jenis: jenis,
      slogan: slogan,
    );
    _current = Bisnis(
        id: id, nama: nama, jenis: jenis, slogan: slogan.trim());
    return null;
  }

  /// Dipanggil saat logout, supaya data usaha tidak terbawa ke akun lain.
  void bersihkan() => _current = null;
}
