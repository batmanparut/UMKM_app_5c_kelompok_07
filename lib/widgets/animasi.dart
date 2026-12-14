import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Memunculkan child dengan efek pudar + naik pelan.
/// [urutan] dipakai untuk memberi jeda bertahap antar elemen (efek berurutan).
/// Hanya diputar sekali saat widget pertama kali dibuat.
class Muncul extends StatelessWidget {
  final Widget child;
  final int urutan;
  final double geser;
  final Duration durasi;

  const Muncul({
    super.key,
    required this.child,
    this.urutan = 0,
    this.geser = 18,
    this.durasi = const Duration(milliseconds: 450),
  });

  @override
  Widget build(BuildContext context) {
    // Hormati pengaturan "kurangi animasi" milik sistem.
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final n = urutan < 0 ? 0 : (urutan > 8 ? 8 : urutan);
    final tunda = Duration(milliseconds: 70 * n);
    final total = durasi + tunda;
    final mulai = tunda.inMilliseconds / total.inMilliseconds;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(mulai, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * geser),
          child: child,
        ),
      ),
    );
  }
}

/// Logo "Arus" (Alir): huruf A dengan garis tengah yang mengalir.
class LogoArus extends StatelessWidget {
  final double ukuran;
  const LogoArus({super.key, this.ukuran = 64});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo Arus',
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          color: AppColors.terang ? AppColors.accent : AppColors.biru,
          borderRadius: BorderRadius.circular(ukuran * 0.24),
        ),
        child: CustomPaint(painter: _AlirPainter()),
      ),
    );
  }
}

class _AlirPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Digambar pada bidang 100 x 100, mengisi 75% bagian tengah kotak.
    canvas.translate(size.width * 0.125, size.height * 0.125);
    canvas.scale(size.width * 0.0075, size.height * 0.0075);

    Paint garis(Color warna, double tebal) => Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final huruf = Path()
      ..moveTo(22, 80)
      ..lineTo(41, 30)
      ..cubicTo(45, 17, 55, 17, 59, 30)
      ..lineTo(78, 80);
    final arus = Path()
      ..moveTo(35, 64)
      ..cubicTo(42, 54, 49, 55, 54, 61)
      ..cubicTo(59, 67, 62, 68, 67, 59);

    canvas.drawPath(huruf, garis(Colors.white, 11));
    canvas.drawPath(arus, garis(AppColors.soft, 8));
  }

  @override
  bool shouldRepaint(_AlirPainter old) => false;
}

/// Latar berisi air yang bergelombang pelan.
/// [tinggi] 0..1 menentukan seberapa penuh airnya.
class KolamAir extends StatefulWidget {
  final double tinggi;
  final Widget child;

  /// Jumlah lapisan gelombang.
  final int lapisan;

  /// Jarak vertikal antar lapisan dan tinggi ombaknya (piksel).
  final double jarak;
  final double amplitudo;

  /// Warna latar dan air khusus; jika kosong mengikuti tema.
  final Color? latar;
  final Color? warnaAir;

  const KolamAir({
    super.key,
    required this.tinggi,
    required this.child,
    this.lapisan = 2,
    this.jarak = 9,
    this.amplitudo = 7,
    this.latar,
    this.warnaAir,
  });

  @override
  State<KolamAir> createState() => _KolamAirState();
}

class _KolamAirState extends State<KolamAir>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: widget.latar ?? AppColors.kolam,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: widget.tinggi),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        child: widget.child,
        builder: (context, tinggi, child) => AnimatedBuilder(
          animation: _c,
          child: child,
          builder: (context, child) => CustomPaint(
            painter: _AirPainter(
                _c.value,
                tinggi,
                widget.warnaAir ?? AppColors.air,
                widget.lapisan,
                widget.jarak,
                widget.amplitudo),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _AirPainter extends CustomPainter {
  final double t;
  final double tinggi;
  final Color warna;
  final int lapisan;
  final double jarak;
  final double amplitudo;
  _AirPainter(this.t, this.tinggi, this.warna, this.lapisan, this.jarak,
      this.amplitudo);

  @override
  void paint(Canvas canvas, Size size) {
    if (tinggi <= 0) return;
    for (var k = 0; k < lapisan; k++) {
      // Lapisan belakang lebih tipis warnanya, lapisan depan pekat.
      final porsi = lapisan == 1 ? 1.0 : k / (lapisan - 1);
      final dasar = size.height * (1 - tinggi) + k * jarak;
      // Kecepatan bilangan bulat agar perulangan animasi tetap mulus.
      final kecepatan = 1 + k ~/ 2;
      final arah = k.isEven ? 1 : -1;
      final fase = t * 2 * math.pi * kecepatan * arah + k * 2;
      final frekuensi = (2.6 + (k % 3) * 0.5) * math.pi;
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width + 6; x += 6) {
        path.lineTo(x,
            dasar + math.sin(x / size.width * frekuensi + fase) * amplitudo);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path,
          Paint()..color = warna.withAlpha((90 + 165 * porsi).round()));
    }
  }

  @override
  bool shouldRepaint(_AirPainter old) =>
      old.t != t || old.tinggi != tinggi || old.warna != warna;
}
