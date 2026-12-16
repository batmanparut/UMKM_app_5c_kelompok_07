import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../db/produk.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/produk_widgets.dart';

/// Dialog konfirmasi penjualan: rincian barang, total, uang diterima, dan
/// kembalian. Mengembalikan jumlah uang yang diterima (null = dibatalkan).
class _DialogBayar extends StatefulWidget {
  final List<MapEntry<Produk, int>> item;
  final int total;
  const _DialogBayar({required this.item, required this.total});

  @override
  State<_DialogBayar> createState() => _DialogBayarState();
}

class _DialogBayarState extends State<_DialogBayar> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  int get _dibayar => int.tryParse(_ctrl.text) ?? 0;

  void _isi(int nilai) {
    setState(() {
      _ctrl.text = '$nilai';
      _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    final total = widget.total;
    final dibayar = _dibayar;
    final cukup = dibayar >= total;

    final String labelSelisih;
    final String nilaiSelisih;
    final Color warnaSelisih;
    if (dibayar == 0) {
      labelSelisih = 'Kembalian';
      nilaiSelisih = '-';
      warnaSelisih = AppColors.textMuted;
    } else if (cukup) {
      labelSelisih = 'Kembalian';
      nilaiSelisih = formatRupiah(dibayar - total);
      warnaSelisih = AppColors.income;
    } else {
      labelSelisih = 'Kurang';
      nilaiSelisih = formatRupiah(total - dibayar);
      warnaSelisih = AppColors.expense;
    }

    return AlertDialog(
      title: const Text('Konfirmasi penjualan'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in widget.item)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${e.value} × ${e.key.nama}',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Text(formatRupiah(e.key.harga * e.value),
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text('Total',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Text(formatRupiah(total),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 18)),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 12,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (cukup) Navigator.pop(context, dibayar);
                },
                decoration: AppTheme.input('Uang diterima', prefixText: 'Rp ')
                    .copyWith(counterText: ''),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Uang pas'),
                    onPressed: () => _isi(total),
                  ),
                  for (final n in const [20000, 50000, 100000])
                    if (n > total)
                      ActionChip(
                        label: Text(formatRupiah(n)),
                        onPressed: () => _isi(n),
                      ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(labelSelisih,
                        style: TextStyle(color: AppColors.textMuted)),
                  ),
                  Text(nilaiSelisih,
                      style: TextStyle(
                          color: warnaSelisih,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: cukup && total > 0
              ? () => Navigator.pop(context, dibayar)
              : null,
          child: const Text('Catat penjualan'),
        ),
      ],
    );
  }
}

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

  /// Menampilkan dialog konfirmasi; hanya bila disetujui penjualan dicatat.
  Future<void> _konfirmasi(List<Produk> data, int total) async {
    final item = <MapEntry<Produk, int>>[
      for (final p in data)
        if ((_keranjang[p.id] ?? 0) > 0) MapEntry(p, _keranjang[p.id]!),
    ];
    final dibayar = await showDialog<int>(
      context: context,
      builder: (_) => _DialogBayar(item: item, total: total),
    );
    if (dibayar == null || !mounted) return;
    await _bayar(total, dibayar);
  }

  Future<void> _bayar(int total, int dibayar) async {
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
          content: Text(dibayar > total
              ? 'Penjualan ${formatRupiah(total)} dicatat. '
                  'Kembalian ${formatRupiah(dibayar - total)}. Stok diperbarui.'
              : 'Penjualan ${formatRupiah(total)} dicatat. Stok diperbarui.'),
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
                  onPressed: (_keranjang.isEmpty || _proses)
                      ? null
                      : () => _konfirmasi(data, total),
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
