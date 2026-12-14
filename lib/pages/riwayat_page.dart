import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../db/tabungan.dart';
import '../db/transaksi.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/ekspor_sheet.dart';

enum _Filter { semua, pemasukan, pengeluaran }

/// Daftar transaksi per bulan, dikelompokkan per hari.
class RiwayatPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const RiwayatPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  _Filter _filter = _Filter.semua;
  List<Transaksi>? _data;
  /// Setor/tarik tabungan bulan ini beserta nama tabungannya.
  List<(SetoranTabungan, String)> _setoran = [];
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
      final list = await DatabaseHelper.instance.daftarTransaksi(
          AuthService.instance.idAdmin,
          bulan: kunciBulan(_bulan));
      final setoran = await DatabaseHelper.instance.daftarSetoranBulan(
          AuthService.instance.idAdmin, kunciBulan(_bulan));
      if (mounted) {
        setState(() {
          _data = list;
          _setoran = setoran;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat riwayat: $e');
    }
  }

  void _pilihBulan(DateTime bulan) {
    setState(() {
      _bulan = bulan;
      _data = null;
      _error = null;
    });
    _muat();
  }

  Future<bool> _konfirmasiHapus(Transaksi t) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text(
            '${t.kategori} • ${formatRupiah(t.jumlah)}\n${tanggalTampil(t.tanggal)}'),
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
    return ya == true;
  }

  Future<void> _hapus(Transaksi t) async {
    try {
      await DatabaseHelper.instance
          .hapusTransaksi(t, AuthService.instance.idAdmin);
      widget.onDataBerubah();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi dihapus.')),
      );
    } catch (e) {
      await _muat();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Gagal menghapus: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final semua = _data;
    final list = semua?.where((t) {
      switch (_filter) {
        case _Filter.semua:
          return true;
        case _Filter.pemasukan:
          return t.isPemasukan;
        case _Filter.pengeluaran:
          return !t.isPemasukan;
      }
    }).toList();

    final masuk = (semua ?? [])
        .where((t) => t.isPemasukan)
        .fold<double>(0, (a, t) => a + t.jumlah);
    final keluar = (semua ?? [])
        .where((t) => !t.isPemasukan)
        .fold<double>(0, (a, t) => a + t.jumlah);

    return Column(
      children: [
        // Pemilih bulan
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: PilihBulan(
                    bulan: _bulan, onPilih: _pilihBulan, bulanKeDepan: 12),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Unduh data (Excel / CSV)',
                onPressed: _data == null
                    ? null
                    : () => bukaEkspor(context,
                        bulan: _bulan, dataBulan: _data!),
                icon: const Icon(Icons.file_download_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Ringkasan bulan
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _Neraca(masuk: masuk, keluar: keluar),
        ),
        const SizedBox(height: 12),

        // Filter
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_Filter>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Filter.semua, label: Text('Semua')),
                ButtonSegment(value: _Filter.pemasukan, label: Text('Masuk')),
                ButtonSegment(
                    value: _Filter.pengeluaran, label: Text('Keluar')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
          ),
        ),
        const SizedBox(height: 4),

        Expanded(child: _daftar(list)),
      ],
    );
  }

  Widget _daftar(List<Transaksi>? list) {
    if (list == null) {
      if (_error == null) {
        return const Center(child: CircularProgressIndicator());
      }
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

    // Kelompokkan per hari. Setor/tarik hanya tampil di filter "Semua" dan
    // tidak ikut dihitung dalam total harian.
    final perHari = <String, List<Object>>{};
    final totalHari = <String, double>{};
    for (final t in list) {
      final kunci = tanggalDb(t.tanggal);
      (perHari[kunci] ??= []).add(t);
      totalHari[kunci] = (totalHari[kunci] ?? 0) +
          (t.isPemasukan ? t.jumlah : -t.jumlah);
    }
    if (_filter == _Filter.semua) {
      for (final s in _setoran) {
        (perHari[tanggalDb(s.$1.tanggal)] ??= []).add(s);
      }
    }

    // Susun baris: judul hari (DateTime) diikuti catatannya.
    final baris = <Object>[];
    final urutHari = perHari.keys.toList()..sort((a, b) => b.compareTo(a));
    for (final kunci in urutHari) {
      baris.add(DateTime.parse(kunci));
      baris.addAll(perHari[kunci]!);
    }

    return RefreshIndicator(
      onRefresh: _muat,
      child: baris.isEmpty
          ? ListView(children: const [
              KosongInfo(
                  icon: Icons.inbox_outlined,
                  teks: 'Tidak ada transaksi di bulan ini.'),
            ])
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
              itemCount: baris.length,
              itemBuilder: (context, i) {
                final item = baris[i];
                if (item is DateTime) {
                  final total = totalHari[tanggalDb(item)] ?? 0;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
                    child: Row(
                      children: [
                        Text('${item.day}',
                            style: AppTheme.judul(fontSize: 30)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              DateFormat('EEEE', 'id_ID').format(item),
                              style: TextStyle(color: AppColors.textMuted)),
                        ),
                        Text(
                            !totalHari.containsKey(tanggalDb(item))
                                ? ''
                                : '${total > 0 ? '+' : ''}${formatRupiah(total)}',
                            style: TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  );
                }
                if (item is (SetoranTabungan, String)) {
                  return _barisTabungan(item.$1, item.$2);
                }
                final t = item as Transaksi;
                return Dismissible(
                  key: ValueKey('${t.tabel}-${t.id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => _konfirmasiHapus(t),
                  onDismissed: (_) {
                    setState(() => _data?.remove(t));
                    _hapus(t);
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: AppColors.expense.withAlpha(60),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child:
                        Icon(Icons.delete_outline, color: AppColors.expense),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Material(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(20),
                      clipBehavior: Clip.antiAlias,
                      // Riwayat hanya untuk dilihat, tidak bisa diubah.
                      child: TransaksiTile(t: t),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Baris setor/tarik (hanya dilihat; dihapus dari halaman tabungannya).
Widget _barisTabungan(SetoranTabungan s, String nama) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(20),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: CircleAvatar(
          radius: 23,
          backgroundColor: AppColors.accent.withAlpha(32),
          child:
              Icon(Icons.savings_outlined, color: AppColors.accent, size: 21),
        ),
        title: Text(s.isSetor ? 'Nabung ke $nama' : 'Tarik dari $nama',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(s.catatan.isEmpty ? 'Tabungan' : s.catatan,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        trailing: Text(formatRupiah(s.jumlah),
            style: TextStyle(
                color: AppColors.accent,
                fontSize: 14,
                fontWeight: FontWeight.w800)),
      ),
    ),
  );
}

/// Selisih bulan ini + bar perbandingan masuk vs keluar.
class _Neraca extends StatelessWidget {
  final double masuk;
  final double keluar;
  const _Neraca({required this.masuk, required this.keluar});

  @override
  Widget build(BuildContext context) {
    final total = masuk + keluar;
    final bagianMasuk = total <= 0 ? 0.5 : masuk / total;
    final selisih = masuk - keluar;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Selisih', style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: KpiValue(
                      value: selisih,
                      color: selisih >= 0 ? AppColors.text : AppColors.expense),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: bagianMasuk,
              minHeight: 12,
              color: total <= 0 ? AppColors.field : AppColors.income,
              backgroundColor:
                  total <= 0 ? AppColors.field : AppColors.expense,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text('Masuk ${formatRingkas(masuk)}',
                    style: TextStyle(
                        color: AppColors.income, fontWeight: FontWeight.w700)),
              ),
              Text('Keluar ${formatRingkas(keluar)}',
                  style: TextStyle(
                      color: AppColors.expense, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
