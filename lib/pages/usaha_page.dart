import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../db/transaksi_usaha.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/animasi.dart';
import '../widgets/common.dart';
import '../widgets/ekspor_usaha_sheet.dart';
import '../widgets/usaha_form.dart';

enum _Tampilan { ringkasan, riwayat }

enum _Filter { semua, penjualan, biaya }

/// Halaman Usaha (UMKM): catat penjualan & biaya, ringkasan laba, dan
/// riwayat usaha. Datanya terpisah dari keuangan pribadi.
class UsahaPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const UsahaPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<UsahaPage> createState() => _UsahaPageState();
}

class _UsahaPageState extends State<UsahaPage> {
  _Tampilan _tampilan = _Tampilan.ringkasan;
  _Filter _filter = _Filter.semua;
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  List<TransaksiUsaha>? _data;
  List<TitikUsaha> _tren = [];
  List<TransaksiUsaha> _dataLalu = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.versiData.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    widget.versiData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final db = DatabaseHelper.instance;
      final id = AuthService.instance.idAdmin;
      final list = await db.daftarUsaha(id, bulan: kunciBulan(_bulan));
      final tren = await db.trenUsaha(id);
      final lalu = await db.daftarUsaha(id,
          bulan: kunciBulan(DateTime(_bulan.year, _bulan.month - 1)));
      if (!mounted) return;
      setState(() {
        _data = list;
        _tren = tren;
        _dataLalu = lalu;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat data usaha: $e');
    }
  }

  void _pilihBulan(DateTime bulan) {
    setState(() {
      _bulan = bulan;
      _data = null;
    });
    _muat();
  }

  Future<void> _catat(JenisUsaha jenis) async {
    if (await bukaFormUsaha(context, jenis: jenis)) {
      widget.onDataBerubah();
    }
  }

  Future<bool?> _konfirmasiHapus(TransaksiUsaha t) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text('"${t.item}" (${formatRupiah(t.total)}) akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.expense,
                  foregroundColor: AppColors.teksDi(AppColors.expense)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
  }

  Future<void> _hapus(TransaksiUsaha t) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await DatabaseHelper.instance
          .hapusUsaha(t, AuthService.instance.idAdmin);
      widget.onDataBerubah();
      messenger.showSnackBar(
          SnackBar(content: Text('Catatan "${t.item}" dihapus.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal menghapus: $e'),
      ));
      _muat();
    }
  }

  // ===================== TAMPILAN =====================

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Tampilan>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: _Tampilan.ringkasan, label: Text('Ringkasan')),
                ButtonSegment(
                    value: _Tampilan.riwayat, label: Text('Riwayat')),
              ],
              selected: {_tampilan},
              onSelectionChanged: (s) => setState(() => _tampilan = s.first),
            ),
          ),
        ),
        _pemilihBulan(),
        const SizedBox(height: 12),
        Expanded(
          child: _tampilan == _Tampilan.ringkasan ? _ringkasan() : _riwayat(),
        ),
      ],
    );
  }

  Widget _pemilihBulan() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: PilihBulan(bulan: _bulan, onPilih: _pilihBulan),
          ),
          if (_tampilan == _Tampilan.riwayat) ...[
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Unduh data usaha (Excel / CSV)',
              onPressed: _data == null
                  ? null
                  : () => bukaEksporUsaha(context,
                      bulan: _bulan, dataBulan: _data!),
              icon: const Icon(Icons.file_download_outlined),
            ),
          ],
        ],
      ),
    );
  }

  /// Tampilan sementara saat data belum siap (memuat / gagal).
  Widget? _status() {
    if (_data != null) return null;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.expense)),
        ),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }

  // ----- Ringkasan -----

  Widget _ringkasan() {
    final status = _status();
    if (status != null) return status;
    final data = _data!;
    final r = RingkasanUsaha.dari(data);
    final lalu = RingkasanUsaha.dari(_dataLalu);
    final terbaru = data.take(3).toList();

    // Laba rata-rata per hari (hari yang sudah berjalan bila bulan ini).
    final sekarang = DateTime.now();
    final bulanIni =
        _bulan.year == sekarang.year && _bulan.month == sekarang.month;
    final hariBerjalan = bulanIni
        ? sekarang.day
        : DateTime(_bulan.year, _bulan.month + 1, 0).day;
    final labaPerHari = r.laba / hariBerjalan;
    final impas = r.omzet > 0 ? _titikImpas(data) : null;

    // Perbandingan laba dengan bulan lalu (hanya jika bulan lalu untung).
    String? banding;
    if (lalu.laba > 0) {
      final p = ((r.laba - lalu.laba) / lalu.laba * 100).round();
      banding = '${p >= 0 ? '▲' : '▼'} ${p.abs()}% dari bulan lalu';
    }

    // Produk terlaris (omzet per item) dan biaya per kategori.
    final omzetItem = <String, double>{};
    final namaItem = <String, String>{};
    final biayaKategori = <String, double>{};
    for (final t in data) {
      if (t.isPenjualan) {
        final kunci = t.item.trim().toLowerCase();
        namaItem.putIfAbsent(kunci, () => t.item.trim());
        omzetItem[kunci] = (omzetItem[kunci] ?? 0) + t.total;
      } else {
        biayaKategori[t.kategori] = (biayaKategori[t.kategori] ?? 0) + t.total;
      }
    }
    final urutItem = omzetItem.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final terlaris = [
      for (final e in urutItem.take(3)) MapEntry(namaItem[e.key]!, e.value),
    ];
    final biayaUrut = biayaKategori.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

        // Kartu laba
        final kartuLaba = Muncul(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: KolamAir(
              // Tinggi air mengikuti margin laba; paling tinggi 60% kartu.
              tinggi: 0.08 +
                  (r.omzet <= 0
                          ? 0.0
                          : (r.margin / 100).clamp(0.0, 1.0).toDouble()) *
                      0.52,
              child: Container(
                constraints: const BoxConstraints(minHeight: 224),
                padding: const EdgeInsets.fromLTRB(24, 18, 14, 22),
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 48,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Usaha • ${bulanTampil(_bulan)}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Laba bulan ini',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 4),
                KpiValue(
                    value: r.laba,
                    color: Colors.white,
                    fontSize: 40,
                    warnaRp: AppColors.soft),
                const SizedBox(height: 30),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        r.omzet <= 0
                            ? 'Belum ada penjualan'
                            : 'Margin ${r.margin.round()}% dari omzet',
                        style: TextStyle(
                            color: AppColors.onSoft,
                            fontSize: 11,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (banding != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(40),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          banding,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ],
            ),
              ),
            ),
          ),
        );

        // Tombol catat (tonal, sama seperti Pemasukan/Pengeluaran di Beranda)
        final aksi = Muncul(
          urutan: 1,
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _catat(JenisUsaha.penjualan),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Penjualan'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.income.withAlpha(34),
                    foregroundColor: AppColors.income,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _catat(JenisUsaha.biaya),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Biaya'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.expense.withAlpha(34),
                    foregroundColor: AppColors.expense,
                    minimumSize: const Size.fromHeight(52),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );

        // Omzet & biaya
        final angka = Muncul(
          urutan: 1,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _KartuAngka(
                  label: 'Omzet bulan ini',
                  ikon: Icons.south_west_rounded,
                  nilai: r.omzet,
                  warna: AppColors.income,
                  keterangan: '${r.nPenjualan} penjualan',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KartuAngka(
                  label: 'Biaya bulan ini',
                  ikon: Icons.north_east_rounded,
                  nilai: r.biaya,
                  warna: AppColors.expense,
                  keterangan: '${r.nBiaya} pengeluaran',
                ),
              ),
            ],
          ),
        );

        // Laba rata-rata per hari & titik impas
        final harian = Muncul(
          urutan: 3,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _KartuAngka(
                  label: 'Laba rata-rata / hari',
                  nilai: labaPerHari,
                  warna: labaPerHari >= 0 ? AppColors.text : AppColors.expense,
                  keterangan: 'dari $hariBerjalan hari',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _KartuImpas(
                  impas: impas,
                  adaData: data.isNotEmpty,
                ),
              ),
            ],
          ),
        );

        // Produk terlaris
        final produk =
            Muncul(urutan: 4, child: _KartuProdukTerlaris(data: terlaris));

        // Biaya per kategori
        final kartuKategori = Muncul(
          urutan: 5,
          child: _KartuBiayaKategori(data: biayaUrut, total: r.biaya),
        );

        // Grafik
        final grafik = Muncul(urutan: 6, child: _GrafikUsaha(tren: _tren));

        // Transaksi terbaru
        final judulTerbaru = Row(
          children: [
            Expanded(
              child: const JudulBagian('Transaksi terbaru'),
            ),
            TextButton(
              onPressed: () => setState(() => _tampilan = _Tampilan.riwayat),
              child: const Text('Lihat semua'),
            ),
          ],
        );
        final daftarTerbaru = AppCard(
          padding: const EdgeInsets.all(6),
          child: terbaru.isEmpty
              ? const KosongInfo(
                  icon: Icons.storefront_outlined,
                  teks: 'Belum ada catatan usaha bulan ini.\n'
                      'Mulai dengan menekan tombol Penjualan atau Biaya.')
              : Column(
                  children: [
                    for (final t in terbaru)
                      _UsahaTile(t: t, denganTanggal: true),
                  ],
                ),
        );

    // Susunannya mengikuti Catatan Pribadi: dua kolom di layar lebar.
    return LayoutBuilder(builder: (context, c) {
      final lebar = c.maxWidth >= 760;
      final tepi = lebar ? 24.0 : 16.0;

      final ringkasan = Column(
        children: [
          aksi,
          const SizedBox(height: 12),
          angka,
          const SizedBox(height: 12),
          harian,
        ],
      );

      Widget duaKolom(Widget kiri, Widget kanan) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: kiri),
              const SizedBox(width: 16),
              Expanded(child: kanan),
            ],
          );

      return ListView(
        padding: EdgeInsets.fromLTRB(tepi, 0, tepi, 24),
        children: [
          if (lebar) ...[
            duaKolom(kartuLaba, ringkasan),
            const SizedBox(height: 16),
            duaKolom(produk, kartuKategori),
          ] else ...[
            kartuLaba,
            const SizedBox(height: 12),
            ringkasan,
            const SizedBox(height: 12),
            produk,
            const SizedBox(height: 12),
            kartuKategori,
          ],
          const SizedBox(height: 16),
          grafik,
          const SizedBox(height: 20),
          judulTerbaru,
          const SizedBox(height: 6),
          daftarTerbaru,
        ],
      );
    });
  }

  /// Hari pertama sejak kapan laba kumulatif bulan ini tidak pernah negatif
  /// lagi (omzet sudah menutup biaya). Null jika belum tercapai.
  DateTime? _titikImpas(List<TransaksiUsaha> data) {
    if (data.isEmpty) return null;
    final harian = <DateTime, double>{};
    for (final t in data) {
      final d = DateTime(t.tanggal.year, t.tanggal.month, t.tanggal.day);
      harian[d] = (harian[d] ?? 0) + (t.isPenjualan ? t.total : -t.total);
    }
    final hari = harian.keys.toList()..sort();
    var kumulatif = 0.0;
    final nilai = <double>[];
    for (final d in hari) {
      kumulatif += harian[d]!;
      nilai.add(kumulatif);
    }
    if (nilai.last < 0) return null;
    var i = nilai.length - 1;
    while (i > 0 && nilai[i - 1] >= 0) {
      i--;
    }
    return hari[i];
  }

  // ----- Riwayat -----

  Widget _riwayat() {
    final status = _status();
    if (status != null) return status;
    final semua = _data!;
    final r = RingkasanUsaha.dari(semua);
    final tampil = semua.where((t) {
      if (_filter == _Filter.penjualan) return t.isPenjualan;
      if (_filter == _Filter.biaya) return !t.isPenjualan;
      return true;
    }).toList();

    final total = r.omzet + r.biaya;
    final flexOmzet = total <= 0 ? 0 : (r.omzet / total * 1000).round();
    final flexBiaya = total <= 0 ? 0 : 1000 - flexOmzet;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Text('Laba bulan ini',
                        style: TextStyle(color: AppColors.textMuted)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: KpiValue(
                            value: r.laba,
                            color: AppColors.text,
                            fontSize: 22),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      children: [
                        if (total <= 0)
                          Expanded(child: ColoredBox(color: AppColors.field))
                        else ...[
                          if (flexOmzet > 0)
                            Expanded(
                                flex: flexOmzet,
                                child: ColoredBox(color: AppColors.income)),
                          if (flexBiaya > 0)
                            Expanded(
                                flex: flexBiaya,
                                child: ColoredBox(color: AppColors.expense)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Omzet ${formatRingkas(r.omzet)}',
                        style: TextStyle(
                            color: AppColors.income,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                    Text('Biaya ${formatRingkas(r.biaya)}',
                        style: TextStyle(
                            color: AppColors.expense,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Filter>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Filter.semua, label: Text('Semua')),
                ButtonSegment(
                    value: _Filter.penjualan, label: Text('Penjualan')),
                ButtonSegment(value: _Filter.biaya, label: Text('Biaya')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: _daftar(tampil)),
      ],
    );
  }

  Widget _daftar(List<TransaksiUsaha> list) {
    if (list.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          KosongInfo(
            icon: Icons.storefront_outlined,
            teks: 'Belum ada catatan usaha di ${bulanTampil(_bulan)}.',
          ),
        ],
      );
    }

    // Kelompokkan per hari (list sudah terurut terbaru dulu).
    final grup = <String, List<TransaksiUsaha>>{};
    for (final t in list) {
      grup.putIfAbsent(tanggalDb(t.tanggal), () => []).add(t);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        for (final item in grup.values) ...[
          _headerHari(item),
          AppCard(
            padding: const EdgeInsets.all(6),
            child: Column(
              children: [
                for (final t in item)
                  Dismissible(
                    key: ValueKey('usaha-${t.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: AppColors.expense,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(Icons.delete_outline,
                          color: AppColors.teksDi(AppColors.expense)),
                    ),
                    confirmDismiss: (_) => _konfirmasiHapus(t),
                    onDismissed: (_) {
                      setState(() => _data?.remove(t));
                      _hapus(t);
                    },
                    child: _UsahaTile(t: t),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _headerHari(List<TransaksiUsaha> item) {
    final d = item.first.tanggal;
    final selisih = item.fold<double>(
        0, (a, t) => a + (t.isPenjualan ? t.total : -t.total));
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: Row(
        children: [
          Text('${d.day}', style: AppTheme.judul(fontSize: 24)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(DateFormat('EEEE, MMM', 'id_ID').format(d),
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
          Text(
            '${selisih > 0 ? '+' : ''}${formatRupiah(selisih)}',
            style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Kartu kecil: label, angka rupiah, dan keterangan jumlah transaksi.
class _KartuAngka extends StatelessWidget {
  final String label;
  final double nilai;
  final Color warna;
  final String keterangan;

  /// Jika diisi, kartu tampil seperti kartu Masuk/Keluar di Beranda:
  /// ikon dalam lingkaran, angka berwarna teks biasa.
  final IconData? ikon;

  const _KartuAngka({
    required this.label,
    required this.nilai,
    required this.warna,
    required this.keterangan,
    this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    if (ikon != null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: warna.withAlpha(32),
              child: Icon(ikon, color: warna, size: 19),
            ),
            const SizedBox(height: 14),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 2),
            KpiValue(value: nilai, color: AppColors.text),
            const SizedBox(height: 4),
            Text(keterangan,
                style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ],
        ),
      );
    }
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 4),
          KpiValue(value: nilai, color: warna, fontSize: 20),
          const SizedBox(height: 4),
          Text(keterangan,
              style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Grafik batang sederhana: omzet vs biaya, 6 bulan terakhir.
class _GrafikUsaha extends StatelessWidget {
  final List<TitikUsaha> tren;
  const _GrafikUsaha({required this.tren});

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    if (tren.isEmpty) return const SizedBox.shrink();

    const tinggiMaks = 110.0;
    final maks = tren.fold<double>(
        0, (a, t) => math.max(a, math.max(t.omzet, t.biaya)));
    double tinggi(double v) =>
        maks <= 0 ? 4 : math.max(4, v / maks * tinggiMaks);

    Widget batang(double v, Color warna) => Container(
          width: 14,
          height: tinggi(v),
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(5),
          ),
        );

    Widget legenda(String teks, Color warna) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: warna, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text(teks,
                style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ],
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: const JudulBagian('Omzet vs biaya'),
              ),
              legenda('Omzet', AppColors.income),
              const SizedBox(width: 10),
              legenda('Biaya', AppColors.expense),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: tinggiMaks + 30,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final t in tren)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            batang(t.omzet, AppColors.income),
                            const SizedBox(width: 4),
                            batang(t.biaya, AppColors.expense),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(bulanPendek(t.bulan),
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu titik impas: tanggal omzet mulai menutup biaya bulan ini.
class _KartuImpas extends StatelessWidget {
  final DateTime? impas;
  final bool adaData;

  const _KartuImpas({required this.impas, required this.adaData});

  @override
  Widget build(BuildContext context) {
    final String teks;
    final Color warna;
    if (impas != null) {
      teks = 'Tercapai ${DateFormat('d MMM', 'id_ID').format(impas!)}';
      warna = AppColors.income;
    } else if (adaData) {
      teks = 'Belum tercapai';
      warna = AppColors.expense;
    } else {
      teks = '-';
      warna = AppColors.textMuted;
    }
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Titik impas',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(teks,
                style: TextStyle(
                    color: warna, fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 4),
          Text('omzet menutup biaya',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

/// Tiga produk dengan omzet terbesar bulan ini.
class _KartuProdukTerlaris extends StatelessWidget {
  final List<MapEntry<String, double>> data;
  const _KartuProdukTerlaris({required this.data});

  @override
  Widget build(BuildContext context) {
    final maks = data.isEmpty ? 1.0 : data.first.value;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: const JudulBagian('Produk terlaris'),
              ),
              Text('omzet',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          if (data.isEmpty)
            const KosongInfo(
                icon: Icons.storefront_outlined,
                teks: 'Belum ada penjualan bulan ini.')
          else
            for (final e in data)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: Text(e.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: maks <= 0 ? 0 : e.value / maks,
                          minHeight: 10,
                          backgroundColor: AppColors.field,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 62,
                      child: Text('Rp ${formatRingkas(e.value)}',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// Biaya bulan ini sebagai satu "pipa" terbagi, plus rincian per kategori.
class _KartuBiayaKategori extends StatelessWidget {
  final List<MapEntry<String, double>> data;
  final double total;
  const _KartuBiayaKategori({required this.data, required this.total});

  @override
  Widget build(BuildContext context) {
    Color warna(int i) => AppColors.kategori[i % AppColors.kategori.length];
    final tampil = data.take(4).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: const JudulBagian('Biaya per kategori'),
              ),
              Text('Rp ${formatRingkas(total)}',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          if (data.isEmpty || total <= 0)
            const KosongInfo(
                icon: Icons.inventory_2_outlined,
                teks: 'Belum ada biaya usaha bulan ini.')
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 28,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < data.length; i++)
                      Expanded(
                        flex: math.max(1, (data[i].value / total * 1000).round()),
                        child: Container(
                          margin: EdgeInsets.only(
                              right: i == data.length - 1 ? 0 : 2),
                          color: warna(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < tampil.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(ikonKategori(tampil[i].key),
                        size: 19, color: warna(i)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(tampil[i].key,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    Text(
                        '${(tampil[i].value / total * 100).toStringAsFixed(0)}%  ',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                    Text(formatRupiah(tampil[i].value),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 13)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Satu baris catatan usaha.
class _UsahaTile extends StatelessWidget {
  final TransaksiUsaha t;
  final bool denganTanggal;

  const _UsahaTile({required this.t, this.denganTanggal = false});

  @override
  Widget build(BuildContext context) {
    final warna = t.isPenjualan ? AppColors.income : AppColors.expense;
    final label = t.isPenjualan ? 'Penjualan' : t.kategori;
    final rincian = '${formatQty(t.qty)} × ${formatRupiah(t.hargaSatuan)}';
    final tgl = denganTanggal
        ? ' • ${DateFormat('d MMM', 'id_ID').format(t.tanggal)}'
        : '';

    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: warna.withAlpha(32),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: Radius.circular(t.isPenjualan ? 18 : 4),
            bottomLeft: Radius.circular(t.isPenjualan ? 4 : 18),
            bottomRight: const Radius.circular(18),
          ),
        ),
        child: Icon(
            t.isPenjualan
                ? Icons.storefront_outlined
                : Icons.inventory_2_outlined,
            color: warna,
            size: 21),
      ),
      title: Text(t.item,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('$label • $rincian$tgl',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      trailing: Text(
        '${t.isPenjualan ? '+' : '-'}${formatRupiah(t.total)}',
        style: TextStyle(
          color: warna,
          fontSize: 14,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
