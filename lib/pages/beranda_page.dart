import 'package:flutter/material.dart';

import '../app_info.dart';
import '../db/database_helper.dart';
import '../db/produk.dart';
import '../db/transaksi_usaha.dart';
import '../services/auth_service.dart';
import '../services/bisnis_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/animasi.dart';
import '../widgets/common.dart';
import '../widgets/produk_widgets.dart';

/// Sapaan menurut jam.
String _sapa() {
  final jam = DateTime.now().hour;
  if (jam >= 4 && jam < 11) return 'Selamat pagi';
  if (jam >= 11 && jam < 15) return 'Selamat siang';
  if (jam >= 15 && jam < 18) return 'Selamat sore';
  return 'Selamat malam';
}

/// Beranda: identitas usaha, ringkasan stok (Aman / Menipis / Habis),
/// omzet & laba bulan ini, dan daftar produk yang perlu di-restock.
class BerandaPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onLihatProduk;

  const BerandaPage(
      {super.key, required this.versiData, required this.onLihatProduk});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  List<Produk>? _produk;
  RingkasanUsaha? _ringkasan;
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
      final produk = await db.daftarProdukUsaha(id);
      final usaha = await db.daftarUsaha(id, bulan: kunciBulan(DateTime.now()));
      if (!mounted) return;
      setState(() {
        _produk = produk;
        _ringkasan = RingkasanUsaha.dari(usaha);
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat beranda: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    final produk = _produk;
    final r = _ringkasan;
    if (produk == null || r == null) {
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

    int hitung(StatusStok s) => produk.where((p) => p.status == s).length;
    final perluRestock = produk
        .where((p) => p.status != StatusStok.aman)
        .toList()
      ..sort((a, b) => a.stok.compareTo(b.stok));

    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Muncul(child: _kartuUsaha()),
          const SizedBox(height: 14),
          Muncul(
            urutan: 1,
            child: Row(
              children: [
                Expanded(
                    child: _KartuStok('Aman', hitung(StatusStok.aman),
                        warnaStok(StatusStok.aman), Icons.check_circle_outline,
                        widget.onLihatProduk)),
                const SizedBox(width: 10),
                Expanded(
                    child: _KartuStok(
                        'Menipis',
                        hitung(StatusStok.menipis),
                        warnaStok(StatusStok.menipis),
                        Icons.warning_amber_rounded,
                        widget.onLihatProduk)),
                const SizedBox(width: 10),
                Expanded(
                    child: _KartuStok('Habis', hitung(StatusStok.habis),
                        warnaStok(StatusStok.habis), Icons.block_outlined,
                        widget.onLihatProduk)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Muncul(
            urutan: 2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _KartuAngka(
                      label: 'Omzet bulan ini',
                      nilai: r.omzet,
                      warna: AppColors.income),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KartuAngka(
                      label: 'Laba bulan ini',
                      nilai: r.laba,
                      warna: r.laba >= 0 ? AppColors.text : AppColors.expense),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Muncul(urutan: 3, child: _kartuRestock(produk, perluRestock)),
        ],
      ),
    );
  }

  Widget _kartuUsaha() {
    final b = BisnisService.instance.current;
    final nama = b?.nama ?? namaApp;
    final jenis = b?.jenis ?? '';
    final slogan = b?.slogan ?? '';

    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: KolamAir(
        tinggi: 0.3,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 210),
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_sapa()}, ${AuthService.instance.current?.username ?? ''}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              Text(nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.judul(
                      fontSize: 30, color: Colors.white, height: 1.15)),
              if (jenis.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.soft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(ikonJenisUsaha(jenis),
                          size: 16, color: AppColors.onSoft),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(jenis,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: AppColors.onSoft,
                                fontSize: 12,
                                fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
              ],
              if (slogan.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(slogan,
                    style: const TextStyle(
                        color: Colors.white70,
                        fontStyle: FontStyle.italic,
                        height: 1.4)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuRestock(List<Produk> semua, List<Produk> perlu) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(6, 18, 6, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: JudulBagian('Perlu restock'),
          ),
          const SizedBox(height: 8),
          if (semua.isEmpty) ...[
            const KosongInfo(
                icon: Icons.inventory_2_outlined,
                teks: 'Belum ada produk.\nMulai dengan menambahkan produk.'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: FilledButton.icon(
                onPressed: widget.onLihatProduk,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah produk'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ] else if (perlu.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.income),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('Semua stok aman. Tidak ada yang perlu diisi.'),
                  ),
                ],
              ),
            )
          else ...[
            for (final p in perlu.take(5))
              ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                leading: GambarProduk(
                    bytes: p.gambar, lebar: 46, tinggi: 46, radius: 14),
                title: Text(p.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Sisa ${p.stok}',
                    style:
                        TextStyle(color: AppColors.textMuted, fontSize: 12)),
                trailing: Text(labelStok(p.status),
                    style: TextStyle(
                        color: warnaStok(p.status),
                        fontWeight: FontWeight.w800,
                        fontSize: 12)),
                onTap: widget.onLihatProduk,
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onLihatProduk,
                child: const Text('Kelola stok'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kartu jumlah produk per status stok.
class _KartuStok extends StatelessWidget {
  final String label;
  final int jumlah;
  final Color warna;
  final IconData ikon;
  final VoidCallback onTap;

  const _KartuStok(this.label, this.jumlah, this.warna, this.ikon, this.onTap);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: warna.withAlpha(32),
            child: Icon(ikon, color: warna, size: 18),
          ),
          const SizedBox(height: 12),
          Text('$jumlah', style: AppTheme.judul(fontSize: 26)),
          Text(label,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Kartu kecil: label dan angka rupiah.
class _KartuAngka extends StatelessWidget {
  final String label;
  final double nilai;
  final Color warna;

  const _KartuAngka(
      {required this.label, required this.nilai, required this.warna});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 4),
          KpiValue(value: nilai, color: warna, fontSize: 20),
        ],
      ),
    );
  }
}
