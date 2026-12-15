import 'package:flutter/material.dart';

import '../app_info.dart';
import '../services/auth_service.dart';
import '../services/bisnis_service.dart';
import '../theme.dart';
import '../widgets/animasi.dart';
import 'login_page.dart';

/// Halaman "Buat Usaha": muncul sekali setelah akun baru masuk.
/// Pengguna mengisi nama usaha, memilih jenis usaha, dan (opsional) slogan.
class BuatUsahaPage extends StatefulWidget {
  final VoidCallback onSelesai;
  const BuatUsahaPage({super.key, required this.onSelesai});

  @override
  State<BuatUsahaPage> createState() => _BuatUsahaPageState();
}

class _BuatUsahaPageState extends State<BuatUsahaPage> {
  static const _jenisLainnya = 'Lainnya';

  final _nama = TextEditingController();
  final _slogan = TextEditingController();
  final _jenisLain = TextEditingController();
  String? _jenis;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nama.dispose();
    _slogan.dispose();
    _jenisLain.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (_loading) return; // cegah simpan ganda (Enter + klik tombol)
    if (_nama.text.trim().length < 2) {
      setState(() => _error = 'Nama usaha minimal 2 huruf.');
      return;
    }
    if (_jenis == null) {
      setState(() => _error = 'Pilih jenis usahamu dulu.');
      return;
    }
    final lain = _jenis == _jenisLainnya;
    final jenis = lain ? _jenisLain.text.trim() : _jenis!;
    if (jenis.isEmpty) {
      setState(() => _error = 'Tulis jenis usahamu pada kolom yang tersedia.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    String? err;
    try {
      debugPrint('simpan: mulai');
      err = await BisnisService.instance
          .buat(nama: _nama.text, jenis: jenis, slogan: _slogan.text)
          .timeout(const Duration(seconds: 15));
      debugPrint('simpan: selesai, err=$err');
    } catch (e) {
      debugPrint('simpan: gagal $e');
      err = 'Gagal menyimpan usaha: $e';
    }
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
      return;
    }
    widget.onSelesai();
  }

  Future<void> _gantiAkun() async {
    await AuthService.instance.logout();
    BisnisService.instance.bersihkan();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    final lain = _jenis == _jenisLainnya;

    return Scaffold(
      body: AuthBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: LogoArus(ukuran: 60)),
            const SizedBox(height: 16),
            Text('Buat Usaha Baru',
                textAlign: TextAlign.center,
                style: AppTheme.judul(fontSize: 28)),
            const SizedBox(height: 6),
            Text(
              'Ceritakan sedikit tentang usahamu.\nHanya perlu diisi sekali.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 22),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.expense.withAlpha(30),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline,
                        color: AppColors.expense, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!,
                          style: TextStyle(color: AppColors.expense)),
                    ),
                  ],
                ),
              ),
            TextField(
              controller: _nama,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: AppTheme.input('Nama usaha',
                  icon: Icons.storefront_outlined, hint: 'mis. Toko Berkah'),
            ),
            const SizedBox(height: 18),
            Text('Jenis usaha', style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (nama, ikon) in jenisUsahaPilihan)
                  ChoiceChip(
                    showCheckmark: false,
                    avatar: Icon(ikon,
                        size: 18,
                        color: _jenis == nama
                            ? AppColors.accent
                            : AppColors.textMuted),
                    label: Text(nama),
                    selected: _jenis == nama,
                    selectedColor: AppColors.accent.withAlpha(50),
                    side: BorderSide(
                        color: _jenis == nama
                            ? AppColors.accent
                            : AppColors.border),
                    onSelected: (_) => setState(() => _jenis = nama),
                  ),
              ],
            ),
            if (lain) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _jenisLain,
                textCapitalization: TextCapitalization.sentences,
                decoration: AppTheme.input('Tulis jenis usahamu',
                    icon: Icons.edit_outlined, hint: 'mis. Percetakan'),
              ),
            ],
            const SizedBox(height: 18),
            TextField(
              controller: _slogan,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _simpan(),
              decoration: AppTheme.input('Slogan (opsional)',
                  icon: Icons.format_quote_outlined,
                  hint: 'mis. Murah, enak, dan segar'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _simpan,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 19),
                shape: const StadiumBorder(),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Mulai kelola usaha',
                      style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _loading ? null : _gantiAkun,
              child: const Text('Ganti akun'),
            ),
          ],
        ),
      ),
    );
  }
}
