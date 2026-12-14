enum JenisTransaksi { pemasukan, pengeluaran }

const List<String> kategoriPemasukan = [
  'Gaji',
  'Proyek',
  'Freelance',
  'Investasi',
  'Bonus',
  'Endorse',
  'Lainnya',
];

const List<String> kategoriPengeluaran = [
  'Makanan',
  'Transport',
  'Kuota',
  'Tagihan',
  'Belanja',
  'Kesehatan',
  'Hiburan',
  'Lainnya',
];

/// Satu transaksi (pemasukan atau pengeluaran).
/// Untuk pemasukan, [kategori] disimpan di kolom `sumber` (sama seperti web lama).
class Transaksi {
  final int? id;
  final JenisTransaksi jenis;
  final DateTime tanggal;
  final String kategori;
  final String deskripsi;
  final double jumlah;

  const Transaksi({
    this.id,
    required this.jenis,
    required this.tanggal,
    required this.kategori,
    required this.deskripsi,
    required this.jumlah,
  });

  bool get isPemasukan => jenis == JenisTransaksi.pemasukan;

  String get tabel => isPemasukan ? 'pemasukan' : 'pengeluaran';
  String get kolomId => isPemasukan ? 'id_pemasukan' : 'id_pengeluaran';
  String get kolomKategori => isPemasukan ? 'sumber' : 'kategori';

  Transaksi copyWith({int? id}) => Transaksi(
        id: id ?? this.id,
        jenis: jenis,
        tanggal: tanggal,
        kategori: kategori,
        deskripsi: deskripsi,
        jumlah: jumlah,
      );

  /// Dari hasil query gabungan (kolom: id, jenis, tanggal, deskripsi, jumlah, kategori).
  factory Transaksi.fromRow(Map<String, Object?> r) => Transaksi(
        id: r['id'] as int,
        jenis: r['jenis'] == 'pemasukan'
            ? JenisTransaksi.pemasukan
            : JenisTransaksi.pengeluaran,
        tanggal: DateTime.parse(r['tanggal'] as String),
        kategori: (r['kategori'] as String?) ?? 'Lainnya',
        deskripsi: (r['deskripsi'] as String?) ?? '',
        jumlah: (r['jumlah'] as num).toDouble(),
      );
}
