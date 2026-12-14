import 'package:flutter/material.dart';

import '../db/transaksi.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'animasi.dart';

/// Kartu membulat besar.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  final Color? color;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.borderColor,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    return Material(
      color: color ?? AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
            color: borderColor ??
                (AppColors.terang ? AppColors.border : Colors.transparent)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Dropdown pemilih bulan: 5 tahun ke belakang sampai bulan ini,
/// ditambah [bulanKeDepan] bulan setelahnya.
class PilihBulan extends StatelessWidget {
  final DateTime bulan;
  final ValueChanged<DateTime> onPilih;
  final int bulanKeDepan;

  const PilihBulan(
      {super.key,
      required this.bulan,
      required this.onPilih,
      this.bulanKeDepan = 0});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    final kini = DateTime.now();
    final daftar = [
      for (var i = bulanKeDepan; i > -60; i--)
        DateTime(kini.year, kini.month + i),
    ];
    if (!daftar.contains(bulan)) daftar.add(bulan);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      child: Row(
        children: [
          Icon(Icons.calendar_month_outlined,
              size: 20, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<DateTime>(
                value: bulan,
                isExpanded: true,
                menuMaxHeight: 320,
                borderRadius: BorderRadius.circular(18),
                dropdownColor: AppColors.card,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                items: [
                  for (final b in daftar)
                    DropdownMenuItem(
                      value: b,
                      child: Text(bulanTampil(b),
                          style: AppTheme.judul(fontSize: 16)),
                    ),
                ],
                onChanged: (b) {
                  if (b != null && b != bulan) onPilih(b);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Judul bagian, dengan keterangan kecil di kanan.
class JudulBagian extends StatelessWidget {
  final String judul;
  final String? kanan;
  const JudulBagian(this.judul, {super.key, this.kanan});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    return Row(
      children: [
        Expanded(
          child: Text(judul,
              style: AppTheme.judul(fontSize: 19)),
        ),
        if (kanan != null)
          Text(kanan!,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    );
  }
}

/// Angka KPI: "Rp" kecil + angka besar, otomatis mengecil jika terlalu panjang.
class KpiValue extends StatelessWidget {
  final double value;
  final Color color;
  final double fontSize;
  final Color? warnaRp;

  const KpiValue(
      {super.key,
      required this.value,
      required this.color,
      this.fontSize = 22,
      this.warnaRp});

  @override
  Widget build(BuildContext context) {
    // Angka "berhitung" naik/turun ke nilai baru setiap kali berubah.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(v < 0 ? '-Rp ' : 'Rp ',
                style: TextStyle(
                    fontSize: fontSize * 0.55,
                    fontWeight: FontWeight.w600,
                    color: warnaRp ?? AppColors.textMuted)),
            Text(formatAngka(v.abs()),
                style: AppTheme.judul(
                        fontSize: fontSize,
                        color: color,
                        letterSpacing: -0.5,
                        height: 1.1)
                    .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      ),
    );
  }
}

IconData ikonKategori(String kategori) {
  switch (kategori) {
    case 'Gaji':
      return Icons.work_outline;
    case 'Proyek':
      return Icons.engineering_outlined;
    case 'Freelance':
      return Icons.laptop_mac;
    case 'Investasi':
      return Icons.trending_up;
    case 'Bonus':
      return Icons.card_giftcard;
    case 'Endorse':
      return Icons.campaign_outlined;
    case 'Makanan':
      return Icons.restaurant;
    case 'Transport':
      return Icons.directions_bus_outlined;
    case 'Kuota':
      return Icons.wifi;
    case 'Tagihan':
      return Icons.receipt_long_outlined;
    case 'Belanja':
      return Icons.shopping_bag_outlined;
    case 'Kesehatan':
      return Icons.medical_services_outlined;
    case 'Hiburan':
      return Icons.movie_outlined;
    default:
      return Icons.more_horiz;
  }
}

/// Satu baris transaksi di daftar.
class TransaksiTile extends StatelessWidget {
  final Transaksi t;
  final VoidCallback? onTap;
  final int urutan;

  const TransaksiTile(
      {super.key, required this.t, this.onTap, this.urutan = 0});

  @override
  Widget build(BuildContext context) {
    final warna = t.isPemasukan ? AppColors.income : AppColors.expense;
    final judul = t.deskripsi.trim().isEmpty ? t.kategori : t.deskripsi;
    return Muncul(
      urutan: urutan,
      geser: 10,
      durasi: const Duration(milliseconds: 350),
      child: ListTile(
        onTap: onTap,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: warna.withAlpha(32),
            // Sudut lancip menunjukkan arah: masuk (bawah) / keluar (atas).
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: Radius.circular(t.isPemasukan ? 18 : 4),
              bottomLeft: Radius.circular(t.isPemasukan ? 4 : 18),
              bottomRight: const Radius.circular(18),
            ),
          ),
          child: Icon(ikonKategori(t.kategori), color: warna, size: 21),
        ),
        title: Text(judul,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${t.kategori} • ${tanggalTampil(t.tanggal)}',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        trailing: Text(
          '${t.isPemasukan ? '+' : '-'}${formatRupiah(t.jumlah)}',
          style: TextStyle(
            color: warna,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class KosongInfo extends StatelessWidget {
  final IconData icon;
  final String teks;
  const KosongInfo({super.key, required this.icon, required this.teks});

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration:
                  BoxDecoration(color: AppColors.field, shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Text(teks,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
