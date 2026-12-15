import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/transaksi_usaha.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/usaha_form.dart';

/// Halaman Catat: catat penjualan atau biaya toko.
class TransaksiPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const TransaksiPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  List<TransaksiUsaha>? _terakhir;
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
      final list = await DatabaseHelper.instance
          .daftarUsaha(AuthService.instance.idAdmin, limit: 5);
      if (!mounted) return;
      setState(() {
        _terakhir = list;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat catatan: $e');
    }
  }

  Future<void> _catat(JenisUsaha jenis) async {
    if (await bukaFormUsaha(context, jenis: jenis)) {
      widget.onDataBerubah();
    }
  }

  Widget _tombol(String label, JenisUsaha jenis, Color warna) => FilledButton.icon(
        onPressed: () => _catat(jenis),
        icon: const Icon(Icons.add_rounded),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: warna,
          foregroundColor: AppColors.teksDi(warna),
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    final data = _terakhir;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _tombol('Catat penjualan', JenisUsaha.penjualan, AppColors.income),
        const SizedBox(height: 12),
        _tombol('Catat biaya', JenisUsaha.biaya, AppColors.expense),
        const SizedBox(height: 24),
        const JudulBagian('Terakhir dicatat'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.all(6),
          child: data == null
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                      child: Text(_error ?? 'Memuat...',
                          style: TextStyle(color: AppColors.textMuted))),
                )
              : data.isEmpty
                  ? const KosongInfo(
                      icon: Icons.edit_note_rounded,
                      teks: 'Belum ada catatan.')
                  : Column(
                      children: [
                        for (final t in data)
                          ListTile(
                            title: Text(t.item),
                            subtitle: Text(
                                '${t.isPenjualan ? 'Penjualan' : t.kategori} • ${tanggalTampil(t.tanggal)}'),
                            trailing: Text(
                              '${t.isPenjualan ? '+' : '-'}${formatRupiah(t.total)}',
                              style: TextStyle(
                                  color: t.isPenjualan
                                      ? AppColors.income
                                      : AppColors.expense,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                      ],
                    ),
        ),
      ],
    );
  }
}
