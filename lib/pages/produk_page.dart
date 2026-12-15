import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../db/produk.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/produk_form.dart';
import '../widgets/produk_widgets.dart';

/// Halaman Produk: daftar produk beserta gambar & status stok
/// (Aman / Menipis / Habis). Pengguna bisa menambah produk baru,
/// menambah stok, mengubah, dan menghapus produk.
class ProdukPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const ProdukPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<ProdukPage> createState() => _ProdukPageState();
}

class _ProdukPageState extends State<ProdukPage> {
  List<Produk>? _data;
  String? _error;
  StatusStok? _filter; // null = semua
  bool _menyiapkan = false;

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
      setState(() {
        _data = list;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat produk: $e');
    }
  }

  Future<void> _tambah() async {
    if (await bukaFormProduk(context)) widget.onDataBerubah();
  }

  Future<void> _ubah(Produk p) async {
    if (await bukaFormProduk(context, produk: p)) widget.onDataBerubah();
  }

  Future<void> _tambahStok(Produk p) async {
    if (await bukaTambahStok(context, p)) widget.onDataBerubah();
  }

  Future<void> _hapus(Produk p) async {
    final messenger = ScaffoldMessenger.of(context);
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('"${p.nama}" akan dihapus beserta stoknya. '
            'Catatan penjualan yang sudah ada tidak ikut terhapus.'),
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
    if (ya != true) return;
    try {
      await DatabaseHelper.instance
          .hapusProduk(p.id!, AuthService.instance.idAdmin);
      widget.onDataBerubah();
      messenger.showSnackBar(
          SnackBar(content: Text('Produk "${p.nama}" dihapus.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal menghapus: $e'),
      ));
    }
  }

  /// Mengisi 6 produk contoh (gambar dari assets/images) dengan stok yang
  /// bervariasi, agar status Aman, Menipis, dan Habis ketiganya terlihat.
  Future<void> _isiContoh() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _menyiapkan = true);
    try {
      final db = DatabaseHelper.instance;
      final id = AuthService.instance.idAdmin;
      for (final c in daftarContohProduk) {
        final bd = await rootBundle.load(c.aset);
        final gambar =
            bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
        await db.tambahProduk(
          Produk(nama: c.nama, harga: c.harga, stok: c.stok, gambar: gambar),
          id,
        );
      }
      widget.onDataBerubah();
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text('${daftarContohProduk.length} produk contoh ditambahkan.'),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal mengisi contoh produk: $e'),
      ));
    } finally {
      if (mounted) setState(() => _menyiapkan = false);
    }
  }

  // ===================== TAMPILAN =====================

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

    final tampil = _filter == null
        ? data
        : data.where((p) => p.status == _filter).toList();
    int hitung(StatusStok s) => data.where((p) => p.status == s).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _tambah,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah produk baru'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
        if (data.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('Semua (${data.length})', null),
                _chip('Aman (${hitung(StatusStok.aman)})', StatusStok.aman),
                _chip('Menipis (${hitung(StatusStok.menipis)})',
                    StatusStok.menipis),
                _chip('Habis (${hitung(StatusStok.habis)})', StatusStok.habis),
              ],
            ),
          ),
        Expanded(
          child: data.isEmpty
              ? _kosong()
              : tampil.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        KosongInfo(
                            icon: Icons.filter_alt_off_outlined,
                            teks: 'Tidak ada produk dengan status ini.'),
                      ],
                    )
                  : RefreshIndicator(
                      onRefresh: _muat,
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 230,
                          mainAxisExtent: 318,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: tampil.length,
                        itemBuilder: (_, i) {
                          final p = tampil[i];
                          return _KartuProduk(
                            produk: p,
                            onUbah: () => _ubah(p),
                            onTambahStok: () => _tambahStok(p),
                            onHapus: () => _hapus(p),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _chip(String label, StatusStok? status) {
    final aktif = _filter == status;
    final warna = status == null ? AppColors.accent : warnaStok(status);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        showCheckmark: false,
        label: Text(label),
        selected: aktif,
        selectedColor: warna.withAlpha(60),
        side: BorderSide(color: aktif ? warna : AppColors.border),
        onSelected: (_) => setState(() => _filter = status),
      ),
    );
  }

  Widget _kosong() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const KosongInfo(
          icon: Icons.inventory_2_outlined,
          teks: 'Belum ada produk.\n'
              'Tambahkan produk pertamamu, atau isi contoh untuk mencoba.',
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _menyiapkan ? null : _isiContoh,
          icon: _menyiapkan
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.auto_awesome_outlined),
          label: Text(_menyiapkan
              ? 'Menyiapkan...'
              : 'Isi ${daftarContohProduk.length} contoh produk'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            shape: const StadiumBorder(),
          ),
        ),
      ],
    );
  }
}

/// Kartu satu produk: gambar, nama, harga, status stok, dan tombol aksi.
class _KartuProduk extends StatelessWidget {
  final Produk produk;
  final VoidCallback onUbah;
  final VoidCallback onTambahStok;
  final VoidCallback onHapus;

  const _KartuProduk({
    required this.produk,
    required this.onUbah,
    required this.onTambahStok,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final p = produk;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onUbah,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 124,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GambarProduk(bytes: p.gambar, radius: 0),
                if (p.status == StatusStok.habis)
                  Container(
                    color: Colors.black54,
                    alignment: Alignment.center,
                    child: const Text('HABIS',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 2),
                Text(formatRupiah(p.harga),
                    style: TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
                const SizedBox(height: 8),
                LencanaStok(p),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onTambahStok,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Stok'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accent.withAlpha(34),
                          foregroundColor: AppColors.accent,
                          visualDensity: VisualDensity.compact,
                          shape: const StadiumBorder(),
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Menu produk',
                      onSelected: (v) {
                        if (v == 'ubah') onUbah();
                        if (v == 'hapus') onHapus();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'ubah', child: Text('Ubah produk')),
                        PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
