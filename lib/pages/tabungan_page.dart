import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/tabungan.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/tabungan_form.dart';

/// Daftar semua kantong tabungan.
class TabunganPage extends StatefulWidget {
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const TabunganPage(
      {super.key, required this.versiData, required this.onDataBerubah});

  @override
  State<TabunganPage> createState() => _TabunganPageState();
}

class _TabunganPageState extends State<TabunganPage> {
  List<Tabungan>? _daftar;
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
      final list = await DatabaseHelper.instance
          .daftarTabungan(AuthService.instance.idAdmin);
      if (mounted) {
        setState(() {
          _daftar = list;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat tabungan: $e');
    }
  }

  Future<void> _baru() async {
    if (await bukaFormTabunganBaru(context)) widget.onDataBerubah();
  }

  void _buka(Tabungan t) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _DetailTabunganPage(
        idTabungan: t.id,
        versiData: widget.versiData,
        onDataBerubah: widget.onDataBerubah,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text('Tabungan', style: AppTheme.judul(fontSize: 22))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _baru,
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        icon: const Icon(Icons.add),
        label: const Text('Tabungan baru'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: _isi(),
        ),
      ),
    );
  }

  Widget _isi() {
    final daftar = _daftar;
    if (daftar == null) {
      return Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
      );
    }

    final total = daftar.fold<double>(0, (a, t) => a + t.terkumpul);

    return ListView(
      // Ruang bawah agar kartu terakhir tidak tertutup tombol.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total tabungan',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 4),
              KpiValue(value: total, color: AppColors.accent, fontSize: 32),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (daftar.isEmpty)
          const KosongInfo(
              icon: Icons.savings_outlined,
              teks: 'Belum ada tabungan.\nTekan "Tabungan baru" untuk mulai.')
        else
          for (final t in daftar)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => _buka(t),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.soft,
                      child: Icon(ikonTabungan(t.ikon),
                          color: AppColors.onSoft, size: 21),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.nama,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                              t.adaTarget
                                  ? '${formatRupiah(t.terkumpul)} dari ${formatRupiah(t.target!)}'
                                  : formatRupiah(t.terkumpul),
                              style: TextStyle(
                                  color: AppColors.textMuted, fontSize: 12)),
                          if (t.adaTarget) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: t.progres,
                                minHeight: 8,
                                color: AppColors.accent,
                                backgroundColor: AppColors.field,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

/// Rincian satu kantong: isi, progres, setor/tarik, dan riwayatnya.
class _DetailTabunganPage extends StatefulWidget {
  final int idTabungan;
  final ValueNotifier<int> versiData;
  final VoidCallback onDataBerubah;

  const _DetailTabunganPage({
    required this.idTabungan,
    required this.versiData,
    required this.onDataBerubah,
  });

  @override
  State<_DetailTabunganPage> createState() => _DetailTabunganPageState();
}

class _DetailTabunganPageState extends State<_DetailTabunganPage> {
  Tabungan? _tabungan;
  List<SetoranTabungan> _riwayat = [];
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
      final semua = await db.daftarTabungan(id);
      final cocok = semua.where((t) => t.id == widget.idTabungan);
      // Sudah dihapus: halaman sedang ditutup, tidak perlu digambar ulang.
      if (cocok.isEmpty) return;
      final riwayat = await db.daftarSetoran(widget.idTabungan, id);
      if (mounted) {
        setState(() {
          _tabungan = cocok.first;
          _riwayat = riwayat;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat tabungan: $e');
    }
  }

  Future<void> _setoran(JenisSetoran jenis) async {
    if (await bukaFormSetoran(context, tabungan: _tabungan!, jenis: jenis)) {
      widget.onDataBerubah();
    }
  }

  Future<bool> _konfirmasi(String judul, String isi) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.expense,
                  foregroundColor: AppColors.teksDi(AppColors.expense)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    return ya == true;
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _hapusCatatan(SetoranTabungan s) async {
    // Isi tabungan tidak boleh menjadi minus.
    if (s.isSetor && _tabungan!.terkumpul - s.jumlah < 0) {
      _pesan('Tidak bisa dihapus: sebagian uang ini sudah ditarik.');
      return;
    }
    final ya = await _konfirmasi('Hapus catatan?',
        '${s.isSetor ? 'Setor' : 'Tarik'} ${formatRupiah(s.jumlah)}\n${tanggalTampil(s.tanggal)}');
    if (!ya) return;
    try {
      await DatabaseHelper.instance
          .hapusSetoran(s.id!, AuthService.instance.idAdmin);
      widget.onDataBerubah();
    } catch (e) {
      if (mounted) _pesan('Gagal menghapus: $e');
    }
  }

  Future<void> _hapusTabungan() async {
    final t = _tabungan!;
    final ya = await _konfirmasi('Hapus "${t.nama}"?',
        'Riwayatnya ikut terhapus. ${formatRupiah(t.terkumpul)} kembali menjadi saldo bebas.');
    if (!ya || !mounted) return;
    final navigator = Navigator.of(context);
    try {
      await DatabaseHelper.instance
          .hapusTabungan(AuthService.instance.idAdmin, t.id);
      navigator.pop();
      widget.onDataBerubah();
    } catch (e) {
      if (mounted) _pesan('Gagal menghapus: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _tabungan;
    return Scaffold(
      appBar: AppBar(
        title: Text(t?.nama ?? 'Tabungan',
            style: AppTheme.judul(fontSize: 22)),
        actions: [
          if (t != null)
            IconButton(
              tooltip: 'Hapus tabungan',
              onPressed: _hapusTabungan,
              icon: Icon(Icons.delete_outline, color: AppColors.expense),
            ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: t == null
              ? Center(
                  child: _error == null
                      ? const CircularProgressIndicator()
                      : Text(_error!, textAlign: TextAlign.center),
                )
              : _isi(t),
        ),
      ),
    );
  }

  Widget _isi(Tabungan t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Terkumpul',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 4),
              KpiValue(
                  value: t.terkumpul, color: AppColors.accent, fontSize: 32),
              if (t.adaTarget) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: t.progres,
                    minHeight: 12,
                    color: AppColors.accent,
                    backgroundColor: AppColors.field,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                    t.tercapai
                        ? 'Target ${formatRupiah(t.target!)} tercapai'
                        : 'Kurang ${formatRupiah(t.kurang)} dari ${formatRupiah(t.target!)}',
                    style: TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _setoran(JenisSetoran.setor),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Setor'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: t.terkumpul <= 0
                    ? null
                    : () => _setoran(JenisSetoran.tarik),
                icon: const Icon(Icons.remove_rounded),
                label: const Text('Tarik'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const JudulBagian('Riwayat'),
        const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.all(6),
          child: _riwayat.isEmpty
              ? const KosongInfo(
                  icon: Icons.inbox_outlined, teks: 'Belum ada setoran.')
              : Column(
                  children: [
                    for (final s in _riwayat)
                      ListTile(
                        leading: Icon(
                            s.isSetor
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            color: s.isSetor
                                ? AppColors.income
                                : AppColors.accent),
                        title: Text(
                            '${s.isSetor ? '+' : '-'}${formatRupiah(s.jumlah)}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(
                            s.catatan.isEmpty
                                ? tanggalTampil(s.tanggal)
                                : '${s.catatan} • ${tanggalTampil(s.tanggal)}',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 12)),
                        trailing: IconButton(
                          tooltip: 'Hapus catatan',
                          onPressed: () => _hapusCatatan(s),
                          icon: const Icon(Icons.delete_outline, size: 20),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
