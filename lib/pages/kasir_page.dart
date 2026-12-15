import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/produk.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/produk_widgets.dart';

/// Halaman Kasir: pilih produk + jumlahnya, lalu "Catat penjualan".
/// Stok produk berkurang otomatis, dan penjualan masuk ke Catatan Usaha.
class KasirPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const KasirPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<KasirPage> createState() => _KasirPageState();
}

class _KasirPageState extends State<KasirPage> {
  List<Produk>? _data;
  String? _error;
  final Map<int, int> _keranjang = {}; // id produk -> jumlah
  bool _proses = false;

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
          .daftarProdukUsaha(AuthService.instance.idAdmin);
      if (!mounted) return;
      final stokPer = {for (final p in list) p.id!: p.stok};
      setState(() {
        _data = list;
        _error = null;
        // Rapikan keranjang bila stok/produk berubah di halaman lain.
        _keranjang.removeWhere(
            (id, qty) => !stokPer.containsKey(id) || stokPer[id]! <= 0);
        _keranjang.updateAll((id, qty) {
          final stok = stokPer[id]!;
          return qty > stok ? stok : qty;
        });
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat produk: $e');
    }
  }

  int get _jumlahBarang => _keranjang.values.fold(0, (a, b) => a + b);

  int _totalHarga(List<Produk> data) {
    var total = 0;
    for (final p in data) {
      total += p.harga * (_keranjang[p.id] ?? 0);
    }
    return total;
  }

  void _ubahQty(Produk p, int delta) {
    final sekarang = _keranjang[p.id!] ?? 0;
    final baru = (sekarang + delta).clamp(0, p.stok).toInt();
    setState(() {
      if (baru == 0) {
        _keranjang.remove(p.id!);
      } else {
        _keranjang[p.id!] = baru;
      }
    });
  }

  Future<void> _bayar(int total) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _proses = true);
    try {
      final err = await DatabaseHelper.instance.jualBanyak(
          Map<int, int>.of(_keranjang), AuthService.instance.idAdmin);
      if (!mounted) return;
      if (err != null) {
        messenger.showSnackBar(SnackBar(
            backgroundColor: Colors.red.shade700, content: Text(err)));
        _muat();
      } else {
        setState(() => _keranjang.clear());
        messenger.showSnackBar(SnackBar(
          backgroundColor: Colors.green.shade700,
          content:
              Text('Penjualan ${formatRupiah(total)} dicatat. Stok diperbarui.'),
        ));
        widget.onDataBerubah();
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal mencatat penjualan: $e'),
      ));
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    final data = _data;
    if (data == null) {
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

    if (data.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          KosongInfo(
            icon: Icons.point_of_sale,
            teks: 'Belum ada produk untuk dijual.\n'
                'Tambahkan produk dulu di menu Produk.',
          ),
        ],
      );
    }

    final total = _totalHarga(data);
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            itemCount: data.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _baris(data[i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          _jumlahBarang == 0
                              ? 'Keranjang kosong'
                              : 'Total ($_jumlahBarang barang)',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12)),
                      const SizedBox(height: 2),
                      KpiValue(
                          value: total.toDouble(),
                          color: AppColors.text,
                          fontSize: 22),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed:
                      (_keranjang.isEmpty || _proses) ? null : () => _bayar(total),
                  style: FilledButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                    shape: const StadiumBorder(),
                  ),
                  child: _proses
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Catat penjualan',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _baris(Produk p) {
    final qty = _keranjang[p.id!] ?? 0;
    final habis = p.status == StatusStok.habis;
    return AppCard(
      padding: const EdgeInsets.all(10),
      borderColor: qty > 0 ? AppColors.accent : null,
      child: Row(
        children: [
          GambarProduk(bytes: p.gambar, lebar: 60, tinggi: 60, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(formatRupiah(p.harga),
                    style: TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
                const SizedBox(height: 2),
                Text('Stok ${p.stok}',
                    style: TextStyle(
                        color: warnaStok(p.status),
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (habis)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text('Habis',
                  style: TextStyle(
                      color: AppColors.expense, fontWeight: FontWeight.w800)),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Kurangi',
                  visualDensity: VisualDensity.compact,
                  onPressed: qty > 0 ? () => _ubahQty(p, -1) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                SizedBox(
                  width: 26,
                  child: Text('$qty',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                IconButton(
                  tooltip: 'Tambah',
                  visualDensity: VisualDensity.compact,
                  onPressed: qty < p.stok ? () => _ubahQty(p, 1) : null,
                  icon: Icon(Icons.add_circle, color: AppColors.accent),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
