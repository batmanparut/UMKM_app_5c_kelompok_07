import 'package:flutter/material.dart';

import '../db/bisnis.dart';
import '../services/bisnis_service.dart';
import '../theme.dart';
import 'buat_usaha_page.dart';
import 'home_shell.dart';

/// Pintu masuk setelah login:
/// - akun belum punya usaha  -> halaman "Buat Usaha"
/// - akun sudah punya usaha  -> halaman utama (HomeShell)
class GerbangUsaha extends StatefulWidget {
  const GerbangUsaha({super.key});

  @override
  State<GerbangUsaha> createState() => _GerbangUsahaState();
}

class _GerbangUsahaState extends State<GerbangUsaha> {
  late Future<Bisnis?> _usaha = BisnisService.instance.muat();

  void _muatUlang() {
    setState(() {
      _usaha = BisnisService.instance.muat();
    });
  }

  /// Dipanggil setelah usaha baru disimpan: datanya sudah ada di memori,
  /// jadi tidak perlu bertanya ke database lagi.
  void _selesaiBuat() {
    setState(() {
      _usaha = Future.value(BisnisService.instance.current);
    });
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    return FutureBuilder<Bisnis?>(
      future: _usaha,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Gagal memuat data usaha:\n${snap.error}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.expense)),
                    const SizedBox(height: 16),
                    FilledButton(
                        onPressed: _muatUlang, child: const Text('Coba lagi')),
                  ],
                ),
              ),
            ),
          );
        }
        if (snap.data == null) {
          return BuatUsahaPage(onSelesai: _selesaiBuat);
        }
        return const HomeShell();
      },
    );
  }
}
