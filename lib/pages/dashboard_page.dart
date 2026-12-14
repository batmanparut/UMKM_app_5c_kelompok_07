import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/tabungan.dart';
import '../db/transaksi.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/animasi.dart';
import '../widgets/common.dart';
import '../widgets/tabungan_form.dart';
import '../widgets/transaksi_form.dart';
import 'riwayat_page.dart';
import 'tabungan_page.dart';

enum _Tampilan { ringkasan, riwayat }

class DashboardPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const DashboardPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardData {
  /// Bulan yang diwakili angka bulanan di bawah.
  final DateTime bulan;
  final double saldo;
  final double masukBulanIni;
  final double keluarBulanIni;
  final Map<String, double> distribusi;
  final List<MapEntry<DateTime, double>> tren;
  final List<Transaksi> terbaru;
  final List<Tabungan> tabungan;

  _DashboardData({
    required this.bulan,
    required this.saldo,
    required this.masukBulanIni,
    required this.keluarBulanIni,
    required this.distribusi,
    required this.tren,
    required this.terbaru,
    required this.tabungan,
  });

  double get totalTabungan =>
      tabungan.fold<double>(0, (a, t) => a + t.terkumpul);

  /// Saldo yang belum dimasukkan ke kantong tabungan mana pun.
  double get saldoBebas => saldo - totalTabungan;

  double get netProfit => masukBulanIni - keluarBulanIni;

  bool get bulanBerjalan {
    final kini = DateTime.now();
    return bulan.year == kini.year && bulan.month == kini.month;
  }

  /// "bulan ini", atau nama bulannya bila melihat bulan lain.
  String get namaBulan => bulanBerjalan ? 'bulan ini' : bulanTampil(bulan);

  /// Bagian pemasukan bulan ini yang belum terpakai (0..1).
  double get sisa => masukBulanIni <= 0
      ? 0
      : (netProfit / masukBulanIni).clamp(0.0, 1.0).toDouble();
}

/// Sapaan menurut jam (04.00 pagi, 11.00 siang, 15.00 sore, 18.00 malam;
/// 00.00-03.59 masih malam).
String _hitungSapa() {
  final jam = DateTime.now().hour;
  if (jam >= 4 && jam < 11) return 'Selamat pagi';
  if (jam >= 11 && jam < 15) return 'Selamat siang';
  if (jam >= 15 && jam < 18) return 'Selamat sore';
  return 'Selamat malam';
}

class _DashboardPageState extends State<DashboardPage> {
  _DashboardData? _data;
  String? _error;
  String _sapa = _hitungSapa();
  Timer? _timerSapa;
  bool _sembunyikan = false;
  _Tampilan _tampilan = _Tampilan.ringkasan;
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);

  void _pilihBulan(DateTime bulan) {
    setState(() => _bulan = bulan);
    _muat();
  }

  @override
  void initState() {
    super.initState();
    widget.versiData.addListener(_muat);
    _muat();
    // Cek tiap 30 detik; layar hanya digambar ulang saat sapaan berganti.
    _timerSapa = Timer.periodic(const Duration(seconds: 30), (_) {
      final baru = _hitungSapa();
      if (mounted && baru != _sapa) setState(() => _sapa = baru);
    });
  }

  @override
  void dispose() {
    _timerSapa?.cancel();
    widget.versiData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final db = DatabaseHelper.instance;
      final id = AuthService.instance.idAdmin;
      final dipilih = _bulan;
      final bulan = kunciBulan(dipilih);

      final totalMasuk = await db.total('pemasukan', id);
      final totalKeluar = await db.total('pengeluaran', id);
      final data = _DashboardData(
        bulan: dipilih,
        saldo: totalMasuk - totalKeluar,
        masukBulanIni: await db.total('pemasukan', id, bulan: bulan),
        keluarBulanIni: await db.total('pengeluaran', id, bulan: bulan),
        distribusi: await db.distribusiPengeluaran(id, bulan),
        tren: await db.trenSaldo(id),
        terbaru: await db.daftarTransaksi(id, limit: 5),
        tabungan: await db.daftarTabungan(id),
      );
      // Abaikan hasil lama bila bulan sudah diganti lagi.
      if (mounted && dipilih == _bulan) {
        setState(() {
          _data = data;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat data: $e');
    }
  }

  Widget _kolam(_DashboardData d, {double tinggiMin = 224}) {
    final String keterangan;
    if (d.masukBulanIni <= 0) {
      keterangan = 'Belum ada pemasukan ${d.namaBulan}';
    } else if (d.netProfit < 0) {
      keterangan = 'Pengeluaran melebihi pemasukan ${d.namaBulan}';
    } else {
      keterangan =
          'Tersisa ${(d.sisa * 100).round()}% dari pemasukan ${d.namaBulan}';
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: KolamAir(
        // Air tidak sampai menutupi angka: paling tinggi 60% kartu.
        tinggi: 0.08 + d.sisa * 0.52,
        child: Container(
          constraints: BoxConstraints(minHeight: tinggiMin),
          padding: const EdgeInsets.fromLTRB(24, 18, 14, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                        '$_sapa, ${AuthService.instance.current?.username ?? ''}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600)),
                  ),
                  IconButton(
                    tooltip: _sembunyikan
                        ? 'Tampilkan saldo'
                        : 'Sembunyikan saldo',
                    onPressed: () =>
                        setState(() => _sembunyikan = !_sembunyikan),
                    icon: Icon(
                        _sembunyikan
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(d.tabungan.isEmpty ? 'Saldo kamu' : 'Saldo bebas',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 4),
              _sembunyikan
                  ? const Text('Rp ••••••',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          height: 1.1))
                  : KpiValue(
                      value: d.saldoBebas,
                      color: Colors.white,
                      warnaRp: AppColors.soft,
                      fontSize: 40),
              if (d.tabungan.isNotEmpty && !_sembunyikan) ...[
                const SizedBox(height: 4),
                Text('Total uang ${formatRupiah(d.saldo)}',
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
              const SizedBox(height: 30),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.soft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(keterangan,
                    style: TextStyle(
                        color: AppColors.onSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sisa bulan ini dibagi sisa hari (termasuk hari ini).
  Widget _jatahHarian(_DashboardData d) {
    // Jatah harian hanya masuk akal untuk bulan berjalan.
    if (!d.bulanBerjalan) {
      return AppCard(
        child: Row(
          children: [
            Expanded(
              child: Text('Selisih ${d.namaBulan}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: _sembunyikan
                  ? const Text('Rp ••••')
                  : KpiValue(
                      value: d.netProfit,
                      color: d.netProfit < 0
                          ? AppColors.expense
                          : AppColors.accent),
            ),
          ],
        ),
      );
    }
    final kini = DateTime.now();
    final sisaHari =
        DateTime(kini.year, kini.month + 1, 0).day - kini.day + 1;
    final jatah = math.max(0.0, d.netProfit) / sisaHari;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Jatah aman per hari',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('Sisa bulan ini dibagi $sisaHari hari',
                    style:
                        TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: _sembunyikan
                ? const Text('Rp ••••')
                : KpiValue(value: jatah, color: AppColors.accent),
          ),
        ],
      ),
    );
  }

  void _bukaTabungan() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TabunganPage(
          versiData: widget.versiData, onDataBerubah: widget.onDataBerubah),
    ));
  }

  /// Ringkasan tabungan; diketuk untuk membuka semua kantong.
  Widget _kartuTabungan(_DashboardData d) {
    return AppCard(
      onTap: _bukaTabungan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Tabungan',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              if (d.tabungan.isNotEmpty)
                Text(
                    _sembunyikan ? 'Rp ••••' : formatRupiah(d.totalTabungan),
                    style: TextStyle(
                        color: AppColors.accent, fontWeight: FontWeight.w800)),
              Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
          if (d.tabungan.isEmpty)
            Text('Buat kantong untuk menyisihkan uang.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12))
          else
            for (final t in d.tabungan.take(3)) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(ikonTabungan(t.ikon),
                      size: 18, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(t.nama,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13)),
                  ),
                  Text(
                      t.adaTarget
                          ? '${(t.progres * 100).floor()}%'
                          : (_sembunyikan
                              ? 'Rp ••••'
                              : formatRupiah(t.terkumpul)),
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
              if (t.adaTarget) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: t.progres,
                    minHeight: 6,
                    color: AppColors.accent,
                    backgroundColor: AppColors.field,
                  ),
                ),
              ],
            ],
        ],
      ),
    );
  }

  Future<void> _catat(JenisTransaksi jenis) async {
    if (await bukaFormTransaksi(context, jenis: jenis)) {
      widget.onDataBerubah();
    }
  }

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
        // IndexedStack: kedua sisi tetap hidup, jadi bulan yang dipilih di
        // Riwayat tidak kembali ke awal saat pindah-pindah.
        Expanded(
          child: IndexedStack(
            index: _tampilan.index,
            sizing: StackFit.expand,
            children: [
              _isiRingkasan(),
              RiwayatPage(
                  versiData: widget.versiData,
                  onDataBerubah: widget.onDataBerubah),
            ],
          ),
        ),
      ],
    );
  }

  Widget _isiRingkasan() {
    final d = _data;
    if (d == null) {
      if (_error != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 42, color: AppColors.expense),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    setState(() => _error = null);
                    _muat();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    return LayoutBuilder(builder: (context, c) {
      final lebar = c.maxWidth >= 760;

      final arus = Row(
        children: [
          Expanded(
              child: _Aliran('Masuk ${d.namaBulan}', d.masukBulanIni, AppColors.income,
                  Icons.south_west_rounded, _sembunyikan)),
          const SizedBox(width: 12),
          Expanded(
              child: _Aliran('Keluar ${d.namaBulan}', d.keluarBulanIni, AppColors.expense,
                  Icons.north_east_rounded, _sembunyikan)),
        ],
      );

      final aksi = Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _catat(JenisTransaksi.pemasukan),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Pemasukan'),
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
              onPressed: () => _catat(JenisTransaksi.pengeluaran),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Pengeluaran'),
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
      );

      final ringkasan = Column(
        children: [
          aksi,
          const SizedBox(height: 12),
          arus,
          const SizedBox(height: 12),
          _jatahHarian(d),
        ],
      );

      final cardSaldo = AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const JudulBagian('Pasang surut saldo', kanan: '6 bulan'),
            const SizedBox(height: 20),
            SizedBox(
                height: lebar ? 240 : 190, child: _GrafikSaldo(tren: d.tren)),
          ],
        ),
      );

      final cardDistribusi = AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JudulBagian('Ke mana mengalir',
                kanan: bulanTampil(d.bulan)),
            const SizedBox(height: 16),
            d.distribusi.isEmpty
                ? KosongInfo(
                    icon: Icons.water_outlined,
                    teks: 'Belum ada pengeluaran ${d.namaBulan}.')
                : _GrafikDistribusi(data: d.distribusi),
          ],
        ),
      );

      return RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          padding:
              EdgeInsets.fromLTRB(lebar ? 24 : 16, 8, lebar ? 24 : 16, 24),
          children: [
            PilihBulan(bulan: _bulan, onPilih: _pilihBulan),
            const SizedBox(height: 12),
            if (lebar)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Disamakan dengan tinggi kolom kanan.
                  Expanded(child: Muncul(child: _kolam(d, tinggiMin: 272))),
                  const SizedBox(width: 16),
                  Expanded(child: Muncul(urutan: 1, child: ringkasan)),
                ],
              )
            else ...[
              Muncul(child: _kolam(d)),
              const SizedBox(height: 12),
              Muncul(urutan: 1, child: ringkasan),
            ],
            SizedBox(height: lebar ? 16 : 12),
            // Tabungan selebar halaman agar dua kolom di atas seimbang.
            Muncul(urutan: 2, child: _kartuTabungan(d)),
            const SizedBox(height: 16),
            if (lebar)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                      flex: 3, child: Muncul(urutan: 2, child: cardSaldo)),
                  const SizedBox(width: 16),
                  Expanded(
                      flex: 2,
                      child: Muncul(urutan: 3, child: cardDistribusi)),
                ],
              )
            else ...[
              Muncul(urutan: 2, child: cardDistribusi),
              const SizedBox(height: 16),
              Muncul(urutan: 3, child: cardSaldo),
            ],
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.fromLTRB(6, 18, 6, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: JudulBagian('Baru saja'),
                  ),
                  const SizedBox(height: 8),
                  if (d.terbaru.isEmpty)
                    const KosongInfo(
                        icon: Icons.inbox_outlined,
                        teks:
                            'Belum ada transaksi.\nTekan tombol + untuk mencatat.')
                  else
                    for (final (i, t) in d.terbaru.indexed)
                      TransaksiTile(urutan: i + 2, t: t),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _Aliran extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final IconData icon;
  final bool sembunyikan;

  const _Aliran(
      this.label, this.value, this.color, this.icon, this.sembunyikan);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withAlpha(32),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 14),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 2),
          sembunyikan
              ? const Text('Rp ••••')
              : KpiValue(value: value, color: AppColors.text),
        ],
      ),
    );
  }
}

class _GrafikSaldo extends StatelessWidget {
  final List<MapEntry<DateTime, double>> tren;
  const _GrafikSaldo({required this.tren});

  @override
  Widget build(BuildContext context) {
    final nilai = tren.map((e) => e.value).toList();
    var minY = math.min(0.0, nilai.reduce(math.min));
    var maxY = math.max(0.0, nilai.reduce(math.max));
    final rentang = maxY - minY;
    if (rentang == 0) {
      maxY = 100000;
    } else {
      maxY += rentang * 0.15;
      if (minY < 0) minY -= rentang * 0.15;
    }
    final interval = (maxY - minY) / 4;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (tren.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 46,
              interval: interval,
              getTitlesWidget: (value, meta) => Text(
                formatRingkas(value),
                style: TextStyle(color: AppColors.textMuted, fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 26,
              getTitlesWidget: (value, meta) {
                final i = value.round();
                if (i < 0 || i >= tren.length || value != i.toDouble()) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(bulanPendek(tren[i].key),
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.tinta,
            getTooltipItems: (spots) => spots
                .map((s) => LineTooltipItem(
                      '${bulanTampil(tren[s.x.round()].key)}\n${formatRupiah(s.y)}',
                      const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < tren.length; i++)
                FlSpot(i.toDouble(), tren[i].value),
            ],
            isCurved: true,
            preventCurveOverShooting: true,
            color: AppColors.accent,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.accent.withAlpha(80),
                  AppColors.accent.withAlpha(0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pengeluaran sebagai satu "pipa" yang terbagi, lalu rincian per kategori.
class _GrafikDistribusi extends StatelessWidget {
  final Map<String, double> data;
  const _GrafikDistribusi({required this.data});

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold<double>(0, (a, b) => a + b);
    final entri = data.entries.toList();
    Color warna(int i) => AppColors.kategori[i % AppColors.kategori.length];

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 28,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < entri.length; i++)
                  Expanded(
                    flex: math.max(1, (entri[i].value / total * 1000).round()),
                    child: Container(
                      margin: EdgeInsets.only(
                          right: i == entri.length - 1 ? 0 : 2),
                      color: warna(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < entri.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(ikonKategori(entri[i].key), size: 19, color: warna(i)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(entri[i].key,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                Text(
                  '${(entri[i].value / total * 100).toStringAsFixed(0)}%  ',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                Text(formatRupiah(entri[i].value),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
      ],
    );
  }
}
