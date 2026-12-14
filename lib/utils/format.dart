import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final NumberFormat _angka = NumberFormat.decimalPattern('id_ID');

/// 1500000 -> "1.500.000"
String formatAngka(num v) => _angka.format(v.round());

/// 1500000 -> "Rp 1.500.000", -2000 -> "-Rp 2.000"
String formatRupiah(num v) {
  final s = 'Rp ${formatAngka(v.abs())}';
  return v < 0 ? '-$s' : s;
}

/// Versi ringkas untuk sumbu grafik: 1.200.000 -> "1,2 jt"
String formatRingkas(num v) {
  final a = v.abs();
  final sign = v < 0 ? '-' : '';
  String f(double x) {
    final str = x.toStringAsFixed(x >= 10 ? 0 : 1).replaceAll('.', ',');
    return str.endsWith(',0') ? str.substring(0, str.length - 2) : str;
  }

  if (a >= 1e9) return '$sign${f(a / 1e9)} M';
  if (a >= 1e6) return '$sign${f(a / 1e6)} jt';
  if (a >= 1e3) return '$sign${f(a / 1e3)} rb';
  return '$sign${a.round()}';
}

/// Format tanggal untuk disimpan di database (sama seperti kolom DATE di MySQL).
String tanggalDb(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Kunci bulan "2026-12".
String kunciBulan(DateTime d) => DateFormat('yyyy-MM').format(d);

String tanggalTampil(DateTime d) => DateFormat('d MMM yyyy', 'id_ID').format(d);

String bulanTampil(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);

String bulanPendek(DateTime d) => DateFormat('MMM', 'id_ID').format(d);

/// Ambil angka dari input berformat ribuan: "1.500.000" -> 1500000
int parseRibuan(String text) =>
    int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Memberi titik pemisah ribuan otomatis saat mengetik jumlah.
///
/// Kursor dijaga tetap di tempatnya: posisinya dihitung dari "berapa digit
/// di sebelah kirinya", lalu dicari lagi di teks yang sudah diberi titik.
/// Jadi mengetik / menghapus di tengah angka tidak melompat ke ujung kanan.
class RibuanInputFormatter extends TextInputFormatter {
  static final _bukanDigit = RegExp(r'[^0-9]');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final mentah = newValue.text;
    var digits = mentah.replaceAll(_bukanDigit, '');
    if (digits.isEmpty) return const TextEditingValue(text: '');

    // 1. Posisi kursor = jumlah digit di sebelah kirinya.
    final sel = newValue.selection;
    final kursor = sel.isValid
        ? math.min(math.max(sel.extentOffset, 0), mentah.length)
        : mentah.length;
    var digitKiri =
        mentah.substring(0, kursor).replaceAll(_bukanDigit, '').length;

    // 2. Pengguna menghapus titik pemisah (digit tidak berubah): hapus digit
    //    di sebelahnya, supaya Backspace / Delete tidak "macet" di titik.
    final digitsLama = oldValue.text.replaceAll(_bukanDigit, '');
    if (mentah.length < oldValue.text.length && digits == digitsLama) {
      final kursorLama =
          oldValue.selection.isValid ? oldValue.selection.extentOffset : kursor;
      final backspace = kursor < kursorLama;
      if (backspace && digitKiri > 0) {
        digits = digits.substring(0, digitKiri - 1) + digits.substring(digitKiri);
        digitKiri -= 1;
      } else if (!backspace && digitKiri < digits.length) {
        digits = digits.substring(0, digitKiri) + digits.substring(digitKiri + 1);
      }
      if (digits.isEmpty) return const TextEditingValue(text: '');
    }

    // 3. Batasi panjang, dan buang nol di depan.
    if (digits.length > 15) digits = digits.substring(0, 15);
    digitKiri = math.min(digitKiri, digits.length);
    final tanpaNol = digits.replaceFirst(RegExp(r'^0+'), '');
    final nolDibuang =
        tanpaNol.isEmpty ? digits.length - 1 : digits.length - tanpaNol.length;
    digitKiri = math.max(0, digitKiri - nolDibuang);

    // 4. Beri titik ribuan, lalu cari posisi kursor yang baru.
    final text = formatAngka(int.parse(digits));
    var offset = 0;
    var hitung = 0;
    while (offset < text.length && hitung < digitKiri) {
      final c = text.codeUnitAt(offset);
      if (c >= 48 && c <= 57) hitung++;
      offset++;
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
