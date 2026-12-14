import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';

class Pengguna {
  final int id;
  final String username;
  const Pengguna(this.id, this.username);
}

/// Login/registrasi lokal. Password disimpan sebagai hash SHA-256 + salt
/// (tidak pernah disimpan dalam bentuk asli).
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _kId = 'session_id_admin';
  static const _kUser = 'session_username';

  Pengguna? _current;
  Pengguna? get current => _current;
  int get idAdmin => _current!.id;

  Future<bool> muatSesi() async {
    _current = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kId);
    await prefs.remove(_kUser);
    return false;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> register(String username, String password) async {
    username = username.trim();
    if (username.isEmpty || password.isEmpty) {
      return 'Username dan password wajib diisi.';
    }
    if (password.length < 4) return 'Password minimal 4 karakter.';

    final db = DatabaseHelper.instance;
    if (await db.cariAdmin(username) != null) {
      return 'Username sudah terdaftar, silakan gunakan nama lain.';
    }
    final salt = _buatSalt();
    await db.tambahAdmin(username, _hash(password, salt), salt);
    return null;
  }

  /// Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> login(String username, String password) async {
    username = username.trim();
    if (username.isEmpty || password.isEmpty) {
      return 'Username dan password harus diisi.';
    }
    final row = await DatabaseHelper.instance.cariAdmin(username);
    if (row == null ||
        _hash(password, row['salt'] as String) != row['password_hash']) {
      return 'Username atau password salah.';
    }
    _current = Pengguna(row['id_admin'] as int, row['username'] as String);
    return null;
  }

  Future<void> logout() async {
    _current = null;
  }

  String _buatSalt() {
    final r = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  String _hash(String password, String salt) {
    var bytes = utf8.encode('$salt:$password');
    var digest = sha256.convert(bytes);
    for (var i = 0; i < 5000; i++) {
      digest = sha256.convert([...digest.bytes, ...bytes]);
    }
    return digest.toString();
  }
}
