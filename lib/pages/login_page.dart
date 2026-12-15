import 'package:flutter/material.dart';

import '../app_info.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/animasi.dart';
import 'gerbang_usaha.dart';
import 'register_page.dart';

/// Latar air bergelombang, dipakai halaman login & daftar.
class AuthBackground extends StatelessWidget {
  final Widget child;
  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return KolamAir(
      tinggi: 0.42,
      lapisan: 5,
      jarak: 38,
      amplitudo: 16,
      // Paduan warna "Laguna".
      latar: const Color(0xFF06424C),
      warnaAir: const Color(0xFF0F9C9C),
      child: SizedBox.expand(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Muncul(
                  geser: 30,
                  durasi: const Duration(milliseconds: 700),
                  child: Material(
                    // Sedikit tembus pandang agar gelombang terasa di belakang.
                    color: AppColors.card.withAlpha(228),
                    borderRadius: BorderRadius.circular(36),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(26, 30, 26, 22),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  final String? pesanSukses;
  const LoginPage({super.key, this.pesanSukses});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _sembunyi = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    String? err;
    try {
      err = await AuthService.instance
          .login(_user.text, _pass.text)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      err = 'Database tidak bisa dibuka: $e';
    }
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const GerbangUsaha(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: child,
        ),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return Scaffold(
      body: AuthBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const LogoArus(ukuran: 72),
                const SizedBox(width: 16),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('arus',
                          style: AppTheme.judul(
                              fontSize: 40, height: 1.1, letterSpacing: -1.8)),
                      Text(sloganApp,
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text('Masuk ke akun Arus',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 24),
            if (widget.pesanSukses != null && _error == null)
              Muncul(child: _Pesan(teks: widget.pesanSukses!, sukses: true)),
            if (_error != null)
              Muncul(
                  key: ValueKey(_error),
                  child: _Pesan(teks: _error!, sukses: false)),
            TextField(
              controller: _user,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              decoration:
                  AppTheme.input('Username', icon: Icons.person_outline),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _pass,
              obscureText: _sembunyi,
              onSubmitted: (_) => _login(),
              autofillHints: const [AutofillHints.password],
              decoration: AppTheme.input(
                'Password',
                icon: Icons.lock_outline,
                suffix: IconButton(
                  tooltip:
                      _sembunyi ? 'Tampilkan password' : 'Sembunyikan password',
                  icon: Icon(
                      _sembunyi ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _sembunyi = !_sembunyi),
                ),
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _loading ? null : _login,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 19),
                shape: const StadiumBorder(),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Masuk', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Belum punya akun?',
                    style: TextStyle(color: AppColors.textMuted)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RegisterPage())),
                  child: const Text('Buat akun baru'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pesan extends StatelessWidget {
  final String teks;
  final bool sukses;
  const _Pesan({required this.teks, required this.sukses});

  @override
  Widget build(BuildContext context) {
    final c = sukses ? AppColors.income : AppColors.expense;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withAlpha(30),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(sukses ? Icons.check_circle_outline : Icons.error_outline,
              color: c, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(teks, style: TextStyle(color: c))),
        ],
      ),
    );
  }
}
