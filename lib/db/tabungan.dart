import 'dart:math' as math;

/// Setor = uang pindah dari saldo bebas ke tabungan. Tarik = sebaliknya.
/// Keduanya BUKAN pemasukan/pengeluaran, jadi tidak mengubah laporan pribadi.
enum JenisSetoran { setor, tarik }

/// Satu "kantong" tabungan, mis. "Laptop baru" (target Rp 2 juta) atau
/// "Dana darurat" (tanpa target).
class Tabungan {
  final int id;
  final String nama;
  final double? target;
  final String ikon;

  /// Setoran dikurangi penarikan.
  final double terkumpul;

  const Tabungan({
    required this.id,
    required this.nama,
    required this.target,
    required this.ikon,
    required this.terkumpul,
  });

  bool get adaTarget => target != null && target! > 0;

  /// 0..1; 0 bila tidak ada target.
  double get progres =>
      adaTarget ? (terkumpul / target!).clamp(0.0, 1.0).toDouble() : 0;

  double get kurang => adaTarget ? math.max(0.0, target! - terkumpul) : 0;

  bool get tercapai => adaTarget && terkumpul >= target!;

  /// Dari hasil query (kolom: id, nama, target, ikon, terkumpul).
  factory Tabungan.fromRow(Map<String, Object?> r) => Tabungan(
        id: r['id'] as int,
        nama: (r['nama'] as String?) ?? '',
        target: (r['target'] as num?)?.toDouble(),
        ikon: (r['ikon'] as String?) ?? 'dompet',
        terkumpul: (r['terkumpul'] as num).toDouble(),
      );
}

/// Satu catatan setor / tarik pada sebuah tabungan.
class SetoranTabungan {
  final int? id;
  final int idTabungan;
  final JenisSetoran jenis;
  final DateTime tanggal;
  final double jumlah;
  final String catatan;

  const SetoranTabungan({
    this.id,
    required this.idTabungan,
    required this.jenis,
    required this.tanggal,
    required this.jumlah,
    this.catatan = '',
  });

  bool get isSetor => jenis == JenisSetoran.setor;

  /// Dari hasil query (kolom: id, id_tabungan, jenis, tanggal, jumlah, catatan).
  factory SetoranTabungan.fromRow(Map<String, Object?> r) => SetoranTabungan(
        id: r['id'] as int,
        idTabungan: r['id_tabungan'] as int,
        jenis: r['jenis'] == 'setor' ? JenisSetoran.setor : JenisSetoran.tarik,
        tanggal: DateTime.parse(r['tanggal'] as String),
        jumlah: (r['jumlah'] as num).toDouble(),
        catatan: (r['catatan'] as String?) ?? '',
      );
}
