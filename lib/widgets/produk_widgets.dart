import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../db/produk.dart';
import '../theme.dart';

/// Warna status stok: Aman (hijau), Menipis (kuning), Habis (merah).
Color warnaStok(StatusStok s) {
  switch (s) {
    case StatusStok.aman:
      return AppColors.income;
    case StatusStok.menipis:
      return AppColors.yellow;
    case StatusStok.habis:
      return AppColors.expense;
  }
}

String labelStok(StatusStok s) {
  switch (s) {
    case StatusStok.aman:
      return 'Aman';
    case StatusStok.menipis:
      return 'Menipis';
    case StatusStok.habis:
      return 'Habis';
  }
}

/// Gambar produk dari data biner di database. Jika belum ada gambar
/// (atau gambarnya rusak), tampil kotak abu-abu dengan ikon.
class GambarProduk extends StatelessWidget {
  final Uint8List? bytes;
  final double? lebar;
  final double? tinggi;
  final double radius;

  const GambarProduk({
    super.key,
    this.bytes,
    this.lebar,
    this.tinggi,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    Widget kosong() => Container(
          color: AppColors.field,
          alignment: Alignment.center,
          child: Icon(Icons.image_outlined, color: AppColors.textFaint),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: lebar,
        height: tinggi,
        child: bytes == null
            ? kosong()
            : Image.memory(
                bytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => kosong(),
              ),
      ),
    );
  }
}

/// Lencana kecil berwarna: "Aman • 20", "Menipis • 3", "Habis • 0".
class LencanaStok extends StatelessWidget {
  final Produk produk;
  const LencanaStok(this.produk, {super.key});

  @override
  Widget build(BuildContext context) {
    final warna = warnaStok(produk.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withAlpha(36),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '${labelStok(produk.status)} • ${produk.stok}',
            style: TextStyle(
                color: warna, fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
