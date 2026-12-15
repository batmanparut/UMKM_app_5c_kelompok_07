import 'dart:typed_data';

/// Status stok sebuah produk.
enum StatusStok { aman, menipis, habis }

/// Stok 1 sampai batas ini dianggap "Menipis". Di atasnya "Aman", 0 = "Habis".
const int batasMenipis = 5;

/// Satu produk / barang dagangan milik usaha. Disimpan di tabel `produk`.
/// Gambar disimpan sebagai data biner (BLOB) di dalam database, jadi
/// otomatis ikut tersimpan lokal di perangkat (Android, Windows, maupun web).
class Produk {
  final int? id;
  final String nama;
  final int harga;
  final int stok;
  final Uint8List? gambar;

  const Produk({
    this.id,
    required this.nama,
    required this.harga,
    required this.stok,
    this.gambar,
  });

  StatusStok get status => stok <= 0
      ? StatusStok.habis
      : (stok <= batasMenipis ? StatusStok.menipis : StatusStok.aman);

  factory Produk.fromRow(Map<String, Object?> r) {
    final g = r['gambar'];
    return Produk(
      id: r['id_produk'] as int,
      nama: r['nama'] as String,
      harga: (r['harga'] as num).toInt(),
      stok: (r['stok'] as num).toInt(),
      gambar: g is Uint8List
          ? g
          : (g is List<int> ? Uint8List.fromList(g) : null),
    );
  }
}

/// Contoh produk (demo) untuk tombol "Isi 6 contoh produk" di halaman Produk.
/// Gambarnya diambil dari folder assets/images/. Stoknya sengaja bervariasi
/// supaya status Aman, Menipis, dan Habis ketiganya terlihat.
class ContohProduk {
  final String nama;
  final int harga;
  final int stok;
  final String aset;
  const ContohProduk(this.nama, this.harga, this.stok, this.aset);
}

const List<ContohProduk> daftarContohProduk = [
  ContohProduk('Nasi Kuning', 15000, 20, 'assets/images/nasi_kuning.png'),
  ContohProduk('Soto Banjar', 18000, 4, 'assets/images/soto_banjar.png'),
  ContohProduk('Es Teh Manis', 5000, 35, 'assets/images/es_teh.png'),
  ContohProduk('Es Kopi Susu', 12000, 3, 'assets/images/es_kopi_susu.png'),
  ContohProduk('Pisang Goreng', 10000, 0, 'assets/images/pisang_goreng.png'),
  ContohProduk('Amplang', 20000, 12, 'assets/images/amplang.png'),
];
