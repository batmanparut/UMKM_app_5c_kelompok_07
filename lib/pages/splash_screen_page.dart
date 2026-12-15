import 'dart:async';

import 'package:flutter/material.dart';

import '../app_info.dart';
import '../theme.dart';
import '../widgets/animasi.dart';
import 'login_page.dart';

/// Lama splash screen tampil. Ketentuan tugas: 5-10 detik.
const Duration durasiSplash = Duration(seconds: 7);

/// Warna ciri khas aplikasi (laguna): sama dengan halaman masuk, jadi
/// perpindahan dari splash ke login terasa menyambung.
const Color _latarLaguna = Color(0xFF06424C);
const Color _airLaguna = Color(0xFF0F9C9C);
const Color _limeAksen = Color(0xFFCCF54A);

/// Layar pembuka: logo aplikasi + nama + slogan, lalu otomatis
/// pindah ke halaman masuk setelah [durasiSplash].
/// Logo ini identitas aplikasi (bukan satu usaha tertentu), karena
/// setiap pengguna membuat usahanya sendiri setelah login.
class SplashScreenPage extends StatefulWidget {
  const SplashScreenPage({super.key});

  @override
  State<SplashScreenPage> createState() => _SplashScreenPageState();
}

class _SplashScreenPageState extends State<SplashScreenPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(durasiSplash, _lanjut);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _lanjut() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const LoginPage(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _latarLaguna,
      body: KolamAir(
        tinggi: 0.42,
        lapisan: 5,
        jarak: 38,
        amplitudo: 16,
        latar: _latarLaguna,
        warnaAir: _airLaguna,
        child: SizedBox.expand(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  const Muncul(
                    durasi: Duration(milliseconds: 900),
                    geser: 24,
                    child: LogoArus(ukuran: 128),
                  ),
                  const SizedBox(height: 24),
                  Muncul(
                    urutan: 2,
                    durasi: const Duration(milliseconds: 900),
                    child: Text(
                      namaApp,
                      style: AppTheme.judul(
                        fontSize: 46,
                        color: Colors.white,
                        letterSpacing: -1.5,
                        height: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Muncul(
                    urutan: 4,
                    durasi: const Duration(milliseconds: 900),
                    child: Text(
                      sloganApp,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                  // Bilah kemajuan mengikuti lama splash.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 240),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: durasiSplash,
                      curve: Curves.easeInOut,
                      builder: (context, v, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: v,
                          minHeight: 6,
                          color: _limeAksen,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Menyiapkan usahamu...',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
