import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/transaksi.dart';
import '../db/transaksi_usaha.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/animasi.dart';
import '../widgets/common.dart';
import '../widgets/tabungan_form.dart';
import '../widgets/transaksi_form.dart';
import '../widgets/usaha_form.dart';

/// Satu baris di daftar "Terakhir dicatat" (gabungan pribadi + usaha).
class _Entri {
  final DateTime tanggal;
  final String judul;
  final String kategori;
  final double jumlah;
  final bool masuk;
  final bool usaha;
  final IconData ikon;

  const _Entri({
    required this.tanggal,
    required this.judul,
    required this.kategori,
    required this.jumlah,
    required this.masuk,
    required this.usaha,
    required this.ikon,
  });
}

/// Halaman Catat (tengah): pilih mau mencatat ke Catatan Pribadi atau
/// Catatan Usaha. Tombol di tiap kartu langsung membuka form yang sesuai.
class TransaksiPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const TransaksiPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  List<_Entri>? _terakhir;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.versiData.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    widget.versiData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final db = DatabaseHelper.instance;
      final id = AuthService.instance.idAdmin;
      final pribadi = await db.daftarTransaksi(id, limit: 4);
      final usaha = await db.daftarUsaha(id, limit: 4);

      final entri = <_Entri>[
        for (final t in pribadi)
          _Entri(
            tanggal: t.tanggal,
            judul: t.deskripsi.isNotEmpty ? t.deskripsi : t.kategori,
            kategori: t.kategori,
            jumlah: t.jumlah,
            masuk: t.isPemasukan,
            usaha: false,
            ikon: ikonKategori(t.kategori),
          ),
        for (final t in usaha)
          _Entri(
            tanggal: t.tanggal,
            judul: t.item,
            kategori: t.isPenjualan ? 'Penjualan' : t.kategori,
            jumlah: t.total,
            masuk: t.isPenjualan,
            usaha: true,
            ikon: t.isPenjualan
                ? Icons.storefront_outlined
                : Icons.inventory_2_outlined,
          ),
      ]..sort((a, b) => b.tanggal.compareTo(a.tanggal));

      if (!mounted) return;
      setState(() {
        _terakhir = entri.take(5).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat catatan: $e');
    }
  }

  Future<void> _catatPribadi(JenisTransaksi jenis) async {
    if (await bukaFormTransaksi(context, jenis: jenis)) {
      widget.onDataBerubah();
    }
  }

  Future<void> _nabung() async {
    if (await bukaSetorCepat(context)) {
      widget.onDataBerubah();
    }
  }

  Future<void> _catatUsaha(JenisUsaha jenis) async {
    if (await bukaFormUsaha(context, jenis: jenis)) {
      widget.onDataBerubah();
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // ikut digambar ulang saat tema diganti
    const masukHijau = Color(0xFF287552);
    const keluarMerah = Color(0xFFAD4A3A);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Mau dicatat ke mana?',
            style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
        const SizedBox(height: 14),

        // ---- Catatan Pribadi ----
        Muncul(
          child: _KartuTujuan(
            ikon: Icons.account_balance_wallet_outlined,
            judul: 'Catatan Pribadi',
            deskripsi: 'Gaji, jajan, tagihan, dan uang harian kamu.',
            latar: AppColors.kolam,
            teks: Colors.white,
            bawah: _TombolTujuan(
              label: 'Nabung',
              ikon: Icons.savings_outlined,
              latar: AppColors.soft,
              teks: AppColors.onSoft,
              onTap: _nabung,
            ),
            tombol: [
              _TombolTujuan(
                label: 'Pemasukan',
                ikon: Icons.south_west_rounded,
                latar: Colors.white,
                teks: masukHijau,
                onTap: () => _catatPribadi(JenisTransaksi.pemasukan),
              ),
              _TombolTujuan(
                label: 'Pengeluaran',
                ikon: Icons.north_east_rounded,
                latar: Colors.white,
                teks: keluarMerah,
                onTap: () => _catatPribadi(JenisTransaksi.pengeluaran),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ---- Catatan Usaha ----
        Muncul(
          urutan: 1,
          child: _KartuTujuan(
            ikon: Icons.storefront_outlined,
            judul: 'Catatan Usaha',
            deskripsi: 'Penjualan dan biaya usaha, terpisah dari uang pribadi.',
            latar: AppColors.soft,
            teks: AppColors.onSoft,
            tombol: [
              _TombolTujuan(
                label: 'Penjualan',
                ikon: Icons.add_rounded,
                latar: AppColors.onSoft,
                teks: Colors.white,
                onTap: () => _catatUsaha(JenisUsaha.penjualan),
              ),
              _TombolTujuan(
                label: 'Biaya',
                ikon: Icons.add_rounded,
                latar: Colors.white,
                teks: AppColors.onSoft,
                onTap: () => _catatUsaha(JenisUsaha.biaya),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        const JudulBagian('Terakhir dicatat'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.all(6),
          child: _daftarTerakhir(),
        ),
      ],
    );
  }

  Widget _daftarTerakhir() {
    final data = _terakhir;
    if (data == null) {
      if (_error != null) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child:
              Text(_error!, style: TextStyle(color: AppColors.expense)),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (data.isEmpty) {
      return const KosongInfo(
          icon: Icons.edit_note_rounded,
          teks: 'Belum ada catatan.\nPilih salah satu tombol di atas.');
    }
    return Column(children: [for (final e in data) _BarisTerakhir(e: e)]);
  }
}

/// Kartu besar tujuan catatan, berisi judul, deskripsi, dan dua tombol.
class _KartuTujuan extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String deskripsi;
  final Color latar;
  final Color teks;
  final List<Widget> tombol;

  /// Tombol tambahan selebar kartu (opsional).
  final Widget? bawah;

  const _KartuTujuan({
    required this.ikon,
    required this.judul,
    required this.deskripsi,
    required this.latar,
    required this.teks,
    required this.tombol,
    this.bawah,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: teks.withAlpha(36),
              shape: BoxShape.circle,
            ),
            child: Icon(ikon, color: teks, size: 22),
          ),
          const SizedBox(height: 12),
          Text(judul,
              style: AppTheme.judul(color: teks, fontSize: 22)),
          const SizedBox(height: 4),
          Text(deskripsi,
              style: TextStyle(color: teks.withAlpha(215), fontSize: 12)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: tombol[0]),
              const SizedBox(width: 10),
              Expanded(child: tombol[1]),
            ],
          ),
          if (bawah != null) ...[
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: bawah),
          ],
        ],
      ),
    );
  }
}

class _TombolTujuan extends StatelessWidget {
  final String label;
  final IconData ikon;
  final Color latar;
  final Color teks;
  final VoidCallback onTap;

  const _TombolTujuan({
    required this.label,
    required this.ikon,
    required this.latar,
    required this.teks,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(ikon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: FilledButton.styleFrom(
        backgroundColor: latar,
        foregroundColor: teks,
        minimumSize: const Size.fromHeight(46),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
      ),
    );
  }
}

/// Baris "Terakhir dicatat" dengan label Pribadi / Usaha.
class _BarisTerakhir extends StatelessWidget {
  final _Entri e;
  const _BarisTerakhir({required this.e});

  @override
  Widget build(BuildContext context) {
    final warna = e.masuk ? AppColors.income : AppColors.expense;
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: warna.withAlpha(32),
          shape: BoxShape.circle,
        ),
        child: Icon(e.ikon, color: warna, size: 20),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(e.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: e.usaha
                  ? AppColors.soft.withAlpha(AppColors.terang ? 255 : 110)
                  : AppColors.accent.withAlpha(36),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(e.usaha ? 'Usaha' : 'Pribadi',
                style: TextStyle(
                    color: e.usaha ? AppColors.text : AppColors.accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      subtitle: Text('${e.kategori} • ${tanggalTampil(e.tanggal)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      trailing: Text(
        '${e.masuk ? '+' : '-'}${formatRupiah(e.jumlah)}',
        style: TextStyle(
            color: warna, fontSize: 14, fontWeight: FontWeight.w800),
      ),
    );
  }
}
