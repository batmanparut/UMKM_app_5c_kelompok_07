import 'package:flutter/material.dart';

/// Identitas aplikasi (bukan identitas satu usaha tertentu).
/// Nama & slogan usaha dibuat oleh pengguna sendiri saat "Buat Usaha".
const String namaApp = 'Arus';
const String sloganApp = 'Kelola usaha, jaga stok, pantau untung';

/// Jenis usaha yang bisa dipilih saat membuat usaha baru.
/// Tambah / ubah daftar ini kalau ingin jenis usaha lain.
const List<(String, IconData)> jenisUsahaPilihan = [
  ('Kuliner', Icons.restaurant),
  ('Fashion & Konveksi', Icons.checkroom),
  ('Toko Kelontong / Retail', Icons.storefront),
  ('Kecantikan & Perawatan', Icons.spa_outlined),
  ('Kerajinan', Icons.palette_outlined),
  ('Pertanian & Perikanan', Icons.agriculture),
  ('Jasa', Icons.handyman_outlined),
  ('Lainnya', Icons.category_outlined),
];

/// Ikon untuk satu jenis usaha. Jenis kustom (diketik pengguna) memakai
/// ikon "Lainnya".
IconData ikonJenisUsaha(String jenis) {
  for (final (nama, ikon) in jenisUsahaPilihan) {
    if (nama == jenis) return ikon;
  }
  return Icons.category_outlined;
}
