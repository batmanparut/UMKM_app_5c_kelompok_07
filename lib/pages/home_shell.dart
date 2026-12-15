import 'package:flutter/material.dart';

import '../app_info.dart';
import '../services/auth_service.dart';
import '../services/bisnis_service.dart';
import '../services/tema_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/animasi.dart';
import '../widgets/tema_toggle.dart';
import 'beranda_page.dart';
import 'kasir_page.dart';
import 'login_page.dart';
import 'produk_page.dart';
import 'usaha_page.dart';

/// Lebar layar mulai dari sini memakai sidebar (tablet / PC).
const double kBreakpointLebar = 760;

/// Lebar layar mulai dari sini sidebar menampilkan teks menu (bukan ikon saja).
const double kBreakpointSidebarPenuh = 1000;

/// 4 menu mengikuti alur usaha:
/// Beranda (ringkasan) -> Produk (kelola produk & stok) -> Kasir (jual,
/// stok berkurang) -> Usaha (catatan penjualan, biaya, dan laba).
const _menu = <(IconData, String, String)>[
  // ikon, nama menu, judul halaman (kosong = nama usaha)
  (Icons.home_outlined, 'Beranda', ''),
  (Icons.inventory_2_outlined, 'Produk', 'Produk & Stok'),
  (Icons.point_of_sale, 'Kasir', 'Kasir'),
  (Icons.storefront_outlined, 'Usaha', 'Catatan Usaha'),
];

/// Kerangka utama setelah login dan usaha dibuat.
/// - Layar sempit (HP): bar atas + BottomNavigationBar 4 menu.
/// - Layar lebar (tablet/PC): sidebar setinggi layar, judul halaman di area konten.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Tab aktif diambil dari TemaService supaya saat tema diganti
  /// (seluruh tampilan dibangun ulang) pengguna tidak kembali ke Beranda.
  int _index = TemaService.instance.tabAktif;

  /// Dinaikkan setiap ada perubahan data, agar semua halaman memuat ulang.
  final ValueNotifier<int> _versiData = ValueNotifier(0);

  String get _namaUsaha => BisnisService.instance.current?.nama ?? namaApp;

  /// Judul halaman: Beranda memakai nama usaha pengguna.
  String _judul(int i) => i == 0 ? _namaUsaha : _menu[i].$3;

  @override
  void dispose() {
    _versiData.dispose();
    super.dispose();
  }

  void _dataBerubah() => _versiData.value++;

  void _pilihTab(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    TemaService.instance.tabAktif = i;
  }

  Future<void> _logout() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text('Kamu akan keluar dari akun ini.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.expense,
                  foregroundColor: AppColors.teksDi(AppColors.expense)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluar')),
        ],
      ),
    );
    if (ya != true) return;
    TemaService.instance.tabAktif = 0;
    await AuthService.instance.logout();
    BisnisService.instance.bersihkan();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  /// Halaman dibungkus agar di layar lebar tidak melar sampai ke tepi.
  /// PrimaryScrollController.none: halaman hidup bersamaan di IndexedStack,
  /// jadi tidak boleh berebut satu ScrollController.
  /// TickerMode: animasi di tab yang tersembunyi dihentikan.
  Widget _halaman(int i, Widget child, double lebarMaks, bool lebar) =>
      TickerMode(
        enabled: i == _index,
        child: PrimaryScrollController.none(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: lebarMaks),
              child: lebar
                  ? Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(_judul(i),
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.judul(fontSize: 30)),
                              ),
                              Text(tanggalTampil(DateTime.now()),
                                  style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 13)),
                            ],
                          ),
                        ),
                        Expanded(child: child),
                      ],
                    )
                  : child,
            ),
          ),
        ),
      );

  Widget _sidebar(bool penuh) {
    final nama = AuthService.instance.current?.username ?? '';
    return Container(
      width: penuh ? 240 : 76,
      color: AppColors.card,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
                  EdgeInsets.fromLTRB(penuh ? 20 : 0, 24, penuh ? 20 : 0, 24),
              child: Row(
                mainAxisAlignment:
                    penuh ? MainAxisAlignment.start : MainAxisAlignment.center,
                children: [
                  const LogoArus(ukuran: 40),
                  if (penuh) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_namaUsaha,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.judul(fontSize: 18)),
                    ),
                  ],
                ],
              ),
            ),
            for (final (i, m) in _menu.indexed)
              _ItemSamping(
                ikon: m.$1,
                label: m.$2,
                aktif: _index == i,
                penuh: penuh,
                onTap: () => _pilihTab(i),
              ),
            const Spacer(),
            Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: penuh ? 12 : 10, vertical: 8),
              child: penuh
                  ? const TemaSegmen()
                  : const Center(child: TemaMenuButton()),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: penuh ? 20 : 0, vertical: 14),
              child: Row(
                mainAxisAlignment:
                    penuh ? MainAxisAlignment.start : MainAxisAlignment.center,
                children: [
                  Tooltip(
                    message: nama,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.field,
                      child: Text(
                        nama.isEmpty ? '?' : nama[0].toUpperCase(),
                        style: TextStyle(
                            color: AppColors.text, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  if (penuh) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(nama,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
            ),
            _ItemSamping(
              ikon: Icons.logout,
              label: 'Keluar',
              aktif: false,
              penuh: penuh,
              warna: AppColors.expense,
              onTap: _logout,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return LayoutBuilder(builder: (context, c) {
      final lebar = c.maxWidth >= kBreakpointLebar;
      final penuh = c.maxWidth >= kBreakpointSidebarPenuh;

      final halaman = [
        _halaman(
            0,
            BerandaPage(
                versiData: _versiData, onLihatProduk: () => _pilihTab(1)),
            720,
            lebar),
        _halaman(
            1,
            ProdukPage(versiData: _versiData, onDataBerubah: _dataBerubah),
            1200,
            lebar),
        _halaman(
            2,
            KasirPage(versiData: _versiData, onDataBerubah: _dataBerubah),
            720,
            lebar),
        _halaman(
            3,
            UsahaPage(versiData: _versiData, onDataBerubah: _dataBerubah),
            1200,
            lebar),
      ];

      // IndexedStack: semua halaman tetap hidup, tidak dimuat ulang.
      final isi = IndexedStack(
        index: _index,
        sizing: StackFit.expand,
        children: halaman,
      );

      if (lebar) {
        return Scaffold(
          body: Row(
            children: [
              _sidebar(penuh),
              Expanded(child: isi),
            ],
          ),
        );
      }

      return Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Text(
            _judul(_index),
            overflow: TextOverflow.ellipsis,
            style: AppTheme.judul(fontSize: 24),
          ),
          // Saat area tampilan nyaris nol (jendela sedang diubah ukurannya),
          // tombol disembunyikan agar bilah atas tidak overflow.
          actions: [
            if (c.maxWidth >= 160) ...[
              const TemaMenuButton(),
              IconButton(
                tooltip: 'Keluar',
                icon: Icon(Icons.logout, color: AppColors.expense),
                onPressed: _logout,
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
        body: isi,
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _index,
          onTap: _pilihTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.card,
          selectedItemColor: AppColors.accent,
          unselectedItemColor: AppColors.textMuted,
          items: [
            for (final m in _menu)
              BottomNavigationBarItem(icon: Icon(m.$1), label: m.$2),
          ],
        ),
      );
    });
  }
}

/// Satu menu di sidebar: ikon + teks (mode penuh) atau ikon saja (mode ringkas).
class _ItemSamping extends StatelessWidget {
  final IconData ikon;
  final String label;
  final bool aktif;
  final bool penuh;
  final Color? warna;
  final VoidCallback onTap;

  const _ItemSamping({
    required this.ikon,
    required this.label,
    required this.aktif,
    required this.penuh,
    required this.onTap,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    final warnaIsi = aktif ? AppColors.onSoft : (warna ?? AppColors.textMuted);

    final isi = Material(
      color: aktif ? AppColors.soft : Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Container(
          height: 50,
          padding: EdgeInsets.symmetric(horizontal: penuh ? 16 : 0),
          child: Row(
            mainAxisAlignment:
                penuh ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Icon(ikon, color: warnaIsi, size: 23),
              if (penuh) ...[
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: warnaIsi),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: penuh ? 12 : 10, vertical: 3),
      child: penuh ? isi : Tooltip(message: label, child: isi),
    );
  }
}
