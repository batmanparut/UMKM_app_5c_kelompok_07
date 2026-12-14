import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme.dart';
import 'login_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _sembunyi = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    FocusScope.of(context).unfocus();
    if (_pass.text != _pass2.text) {
      setState(() => _error = 'Konfirmasi password tidak sama.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    String? err;
    try {
      err = await AuthService.instance
          .register(_user.text, _pass.text)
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
      MaterialPageRoute(
        builder: (_) => LoginPage(
            pesanSukses:
                'Akun berhasil dibuat. Silakan login dengan username: ${_user.text.trim()}'),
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
            Text('Daftar Akun',
                textAlign: TextAlign.center,
                style: AppTheme.judul(fontSize: 30)),
            const SizedBox(height: 6),
            Text('Daftar untuk mulai mengelola keuanganmu',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 24),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.expense.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.expense.withAlpha(120)),
                ),
                child: Text(_error!, style: TextStyle(color: AppColors.expense)),
              ),
            TextField(
              controller: _user,
              textInputAction: TextInputAction.next,
              decoration: AppTheme.input('Username',
                  icon: Icons.person_outline, hint: 'Buat username baru'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pass,
              obscureText: _sembunyi,
              textInputAction: TextInputAction.next,
              decoration: AppTheme.input(
                'Password',
                icon: Icons.lock_outline,
                hint: 'Minimal 4 karakter',
                suffix: IconButton(
                  icon: Icon(
                      _sembunyi ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _sembunyi = !_sembunyi),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _pass2,
              obscureText: _sembunyi,
              onSubmitted: (_) => _daftar(),
              decoration: AppTheme.input('Ulangi password',
                  icon: Icons.lock_reset),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _loading ? null : _daftar,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 19),
                shape: const StadiumBorder(),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Daftar sekarang',
                      style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Sudah punya akun?',
                    style: TextStyle(color: AppColors.textMuted)),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Login di sini'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
