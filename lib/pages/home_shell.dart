import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/tema_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/animasi.dart';
import '../widgets/tema_toggle.dart';
import 'dashboard_page.dart';
import 'login_page.dart';
import 'transaksi_page.dart';
import 'usaha_page.dart';

/// Lebar layar mulai dari sini memakai sidebar (tablet / PC).
const double kBreakpointLebar = 760;

/// Lebar layar mulai dari sini sidebar menampilkan teks menu (bukan ikon saja).
const double kBreakpointSidebarPenuh = 1000;

/// Kerangka utama setelah login.
/// - Layar sempit (HP): bar atas + dok navigasi melayang.
/// - Layar lebar (tablet/PC): sidebar setinggi layar, judul halaman di area konten.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Tab aktif diambil dari TemaService supaya saat tema diganti
  /// (seluruh tampilan dibangun ulang) pengguna tidak kembali ke Dashboard.
  int _index = TemaService.instance.tabAktif;

  /// Dinaikkan setiap ada perubahan data, agar semua halaman memuat ulang.
  final ValueNotifier<int> _versiData = ValueNotifier(0);

  static const _judul = ['Arus kamu', 'Catat', 'Catatan Usaha'];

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
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  /// Halaman dibungkus agar di layar lebar tidak melar sampai ke tepi.
  /// PrimaryScrollController.none: tiga halaman hidup bersamaan di IndexedStack,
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
                                child: Text(_judul[i],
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
                    Text('arus',
                        style: AppTheme.judul(
                            fontSize: 26, letterSpacing: -1)),
                  ],
                ],
              ),
            ),
            _ItemSamping(
              ikon: Icons.water_drop_outlined,
              label: 'Catatan Pribadi',
              aktif: _index == 0,
              penuh: penuh,
              onTap: () => _pilihTab(0),
            ),
            _ItemSamping(
              ikon: Icons.add_rounded,
              label: 'Catat',
              aktif: _index == 1,
              penuh: penuh,
              onTap: () => _pilihTab(1),
            ),
            _ItemSamping(
              ikon: Icons.storefront_outlined,
              label: 'Catatan Usaha',
              aktif: _index == 2,
              penuh: penuh,
              onTap: () => _pilihTab(2),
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

  /// Dok navigasi melayang dengan tombol "Catat" menonjol di tengah.
  Widget _dok() {
    Widget item(int i, IconData ikon, String label) {
      final aktif = _index == i;
      final warna = aktif
          ? Colors.white
          : (AppColors.terang
              ? const Color(0xFFB9C2C0)
              : const Color(0xFF9097BF));
      return Expanded(
        child: Semantics(
          button: true,
          selected: aktif,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () => _pilihTab(i),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(ikon, color: aktif ? AppColors.soft : warna, size: 23),
                const SizedBox(height: 2),
                Text(label,
                    maxLines: 1,
                    style: TextStyle(
                        color: warna,
                        fontSize: 11,
                        fontWeight:
                            aktif ? FontWeight.w800 : FontWeight.w500)),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
        child: Material(
          color: AppColors.terang ? AppColors.text : const Color(0xFF1A2040),
          borderRadius: BorderRadius.circular(34),
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                item(0, Icons.water_drop_outlined, 'Catatan Pribadi'),
                Semantics(
                  button: true,
                  selected: _index == 1,
                  label: 'Catat',
                  child: GestureDetector(
                    onTap: () => _pilihTab(1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      width: _index == 1 ? 96 : 76,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.soft,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Icon(Icons.add_rounded,
                          color: AppColors.onSoft, size: 30),
                    ),
                  ),
                ),
                item(2, Icons.storefront_outlined, 'Catatan Usaha'),
              ],
            ),
          ),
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
            DashboardPage(versiData: _versiData, onDataBerubah: _dataBerubah),
            1200,
            lebar),
        _halaman(
            1,
            TransaksiPage(versiData: _versiData, onDataBerubah: _dataBerubah),
            720,
            lebar),
        _halaman(
            2,
            UsahaPage(versiData: _versiData, onDataBerubah: _dataBerubah),
            1200,
            lebar),
      ];

      // IndexedStack: ketiga halaman tetap hidup, tidak dimuat ulang.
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
            _judul[_index],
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
        bottomNavigationBar: _dok(),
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
