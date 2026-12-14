import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/transaksi_usaha.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/ekspor_usaha.dart';
import '../utils/format.dart';
import '../utils/simpan_file.dart';
import 'common.dart';

/// Membuka menu unduh data USAHA (CSV / Excel) dari halaman Usaha.
/// Terpisah dari unduhan keuangan pribadi di halaman Catat.
Future<void> bukaEksporUsaha(
  BuildContext context, {
  required DateTime bulan,
  required List<TransaksiUsaha> dataBulan,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _EksporUsahaSheet(bulan: bulan, dataBulan: dataBulan),
  );
}

class _EksporUsahaSheet extends StatefulWidget {
  final DateTime bulan;
  final List<TransaksiUsaha> dataBulan;
  const _EksporUsahaSheet({required this.bulan, required this.dataBulan});

  @override
  State<_EksporUsahaSheet> createState() => _EksporUsahaSheetState();
}

class _EksporUsahaSheetState extends State<_EksporUsahaSheet> {
  bool _semua = false; // false = bulan terpilih, true = seluruh data
  bool _proses = false;
  bool _gagalMuatSemua = false;
  List<TransaksiUsaha>? _dataSemua;

  @override
  void initState() {
    super.initState();
    _muatSemua();
  }

  Future<void> _muatSemua() async {
    try {
      final d = await DatabaseHelper.instance
          .daftarUsaha(AuthService.instance.idAdmin);
      if (mounted) setState(() => _dataSemua = d);
    } catch (_) {
      if (mounted) setState(() => _gagalMuatSemua = true);
    }
  }

  List<TransaksiUsaha>? get _data => _semua ? _dataSemua : widget.dataBulan;

  Future<void> _unduh({required bool xlsx}) async {
    final data = _data;
    if (data == null || data.isEmpty || _proses) return;
    setState(() => _proses = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final periode = _semua ? 'Semua data' : bulanTampil(widget.bulan);
    final penanda =
        _semua ? 'Semua_${tanggalDb(DateTime.now())}' : kunciBulan(widget.bulan);
    final nama = 'Arus_Usaha_$penanda.${xlsx ? 'xlsx' : 'csv'}';

    try {
      final bytes = xlsx
          ? EksporUsaha.excel(data, periode: periode)
          : EksporUsaha.csv(data);
      final pesan = await simpanFile(
        nama: nama,
        bytes: bytes,
        mime: xlsx
            ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
            : 'text/csv',
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        duration: const Duration(seconds: 5),
        content: Text(pesan),
      ));
    } catch (e) {
      if (mounted) setState(() => _proses = false);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal mengunduh: $e'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final jumlah = data?.length;
    final kosong = jumlah == 0;
    final siap = data != null && !kosong && !_proses;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Unduh Data Usaha',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
                'Hanya transaksi usaha. Keuangan pribadi diunduh terpisah dari halaman Catat.',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 20),

            // Cakupan data
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                    value: false, label: Text(bulanTampil(widget.bulan))),
                const ButtonSegment(value: true, label: Text('Semua data')),
              ],
              selected: {_semua},
              onSelectionChanged: (s) => setState(() => _semua = s.first),
            ),
            const SizedBox(height: 12),

            // Info jumlah
            Row(
              children: [
                Icon(Icons.info_outline,
                    size: 16, color: AppColors.textFaint),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _semua && _gagalMuatSemua
                        ? 'Gagal memuat data usaha.'
                        : jumlah == null
                            ? 'Menghitung...'
                            : kosong
                                ? 'Tidak ada transaksi usaha untuk diunduh.'
                                : '$jumlah transaksi usaha akan diunduh.',
                    style: TextStyle(
                        color: (kosong || (_semua && _gagalMuatSemua))
                            ? AppColors.expense
                            : AppColors.textMuted,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _Pilihan(
              ikon: Icons.grid_on_rounded,
              judul: 'Excel (.xlsx)',
              deskripsi: 'Lembar Transaksi Usaha dan lembar Laba Rugi.',
              aktif: siap,
              onTap: () => _unduh(xlsx: true),
            ),
            const SizedBox(height: 12),
            _Pilihan(
              ikon: Icons.description_outlined,
              judul: 'CSV (.csv)',
              deskripsi: 'Teks sederhana, cocok untuk diimpor ke aplikasi lain.',
              aktif: siap,
              onTap: () => _unduh(xlsx: false),
            ),

            if (_proses) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

class _Pilihan extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String deskripsi;
  final bool aktif;
  final VoidCallback onTap;

  const _Pilihan({
    required this.ikon,
    required this.judul,
    required this.deskripsi,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: aktif ? 1 : 0.45,
      child: AppCard(
        onTap: aktif ? onTap : null,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.accent.withAlpha(36),
              child: Icon(ikon, color: AppColors.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(deskripsi,
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.download_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
