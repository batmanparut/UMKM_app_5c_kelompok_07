/// Jenis catatan usaha: uang masuk dari jualan, atau biaya yang dikeluarkan.
enum JenisUsaha { penjualan, biaya }

const List<String> kategoriPenjualanUsaha = [
  'Produk',
  'Jasa',
  'Pesanan',
  'Lainnya',
];

const List<String> kategoriBiayaUsaha = [
  'Bahan baku',
  'Gaji karyawan',
  'Sewa',
  'Listrik & air',
  'Ongkir',
  'Promosi',
  'Peralatan',
  'Lainnya',
];

/// 3 -> "3", 2.5 -> "2,5"
String formatQty(double q) =>
    q == q.roundToDouble() ? q.round().toString() : q.toString().replaceAll('.', ',');

/// Satu catatan usaha (penjualan atau biaya). Disimpan di tabel
/// `usaha_transaksi`, terpisah dari pemasukan/pengeluaran pribadi.
class TransaksiUsaha {
  final int? id;
  final JenisUsaha jenis;
  final DateTime tanggal;
  final String item;
  final String kategori;
  final double qty;
  final double hargaSatuan;
  final String catatan;

  const TransaksiUsaha({
    this.id,
    required this.jenis,
    required this.tanggal,
    required this.item,
    required this.kategori,
    required this.qty,
    required this.hargaSatuan,
    this.catatan = '',
  });

  bool get isPenjualan => jenis == JenisUsaha.penjualan;

  /// Total = qty x harga satuan (dibulatkan ke rupiah).
  double get total => (qty * hargaSatuan).roundToDouble();

  /// Dari hasil query (kolom: id, jenis, tanggal, item, kategori, qty,
  /// harga_satuan, jumlah, catatan).
  factory TransaksiUsaha.fromRow(Map<String, Object?> r) => TransaksiUsaha(
        id: r['id'] as int,
        jenis: r['jenis'] == 'penjualan'
            ? JenisUsaha.penjualan
            : JenisUsaha.biaya,
        tanggal: DateTime.parse(r['tanggal'] as String),
        item: (r['item'] as String?) ?? '',
        kategori: (r['kategori'] as String?) ?? 'Lainnya',
        qty: (r['qty'] as num).toDouble(),
        hargaSatuan: (r['harga_satuan'] as num).toDouble(),
        catatan: (r['catatan'] as String?) ?? '',
      );
}

/// Angka ringkasan usaha untuk satu kumpulan transaksi (biasanya satu bulan).
class RingkasanUsaha {
  final double omzet;
  final double biaya;
  final int nPenjualan;
  final int nBiaya;

  const RingkasanUsaha({
    required this.omzet,
    required this.biaya,
    required this.nPenjualan,
    required this.nBiaya,
  });

  double get laba => omzet - biaya;

  /// Laba dibanding omzet, dalam persen. 0 jika belum ada penjualan.
  double get margin => omzet <= 0 ? 0 : laba / omzet * 100;

  factory RingkasanUsaha.dari(List<TransaksiUsaha> data) {
    double omzet = 0, biaya = 0;
    int nJual = 0, nBiaya = 0;
    for (final t in data) {
      if (t.isPenjualan) {
        omzet += t.total;
        nJual++;
      } else {
        biaya += t.total;
        nBiaya++;
      }
    }
    return RingkasanUsaha(
        omzet: omzet, biaya: biaya, nPenjualan: nJual, nBiaya: nBiaya);
  }
}

/// Satu titik grafik: omzet dan biaya pada satu bulan.
class TitikUsaha {
  final DateTime bulan;
  final double omzet;
  final double biaya;
  const TitikUsaha(this.bulan, this.omzet, this.biaya);
}
