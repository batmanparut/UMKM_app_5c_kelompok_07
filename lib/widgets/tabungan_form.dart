import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/tabungan.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Pilihan ikon untuk sebuah tabungan (kunci disimpan di database).
const Map<String, IconData> ikonTabunganPilihan = {
  'dompet': Icons.savings_outlined,
  'laptop': Icons.laptop_mac_outlined,
  'darurat': Icons.shield_outlined,
  'liburan': Icons.flight_takeoff_outlined,
  'rumah': Icons.home_outlined,
  'kendaraan': Icons.directions_car_outlined,
  'sekolah': Icons.school_outlined,
  'hadiah': Icons.card_giftcard_outlined,
};

IconData ikonTabungan(String kunci) =>
    ikonTabunganPilihan[kunci] ?? Icons.savings_outlined;

Future<T?> _bukaSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: builder,
  );
}

Widget _pegangan() => Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
            color: AppColors.border, borderRadius: BorderRadius.circular(2)),
      ),
    );

// ===================== TABUNGAN BARU =====================

/// Form membuat tabungan baru. Mengembalikan true jika tersimpan.
Future<bool> bukaFormTabunganBaru(BuildContext context) async {
  final hasil =
      await _bukaSheet<bool>(context, (_) => const _FormTabunganBaru());
  return hasil ?? false;
}

class _FormTabunganBaru extends StatefulWidget {
  const _FormTabunganBaru();

  @override
  State<_FormTabunganBaru> createState() => _FormTabunganBaruState();
}

class _FormTabunganBaruState extends State<_FormTabunganBaru> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _target = TextEditingController();
  String _ikon = 'dompet';
  bool _menyimpan = false;

  @override
  void dispose() {
    _nama.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final target = parseRibuan(_target.text);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await DatabaseHelper.instance.tambahTabungan(
        AuthService.instance.idAdmin,
        _nama.text,
        target > 0 ? target.toDouble() : null,
        _ikon,
      );
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text('Tabungan "${_nama.text.trim()}" dibuat.'),
      ));
    } catch (e) {
      if (mounted) setState(() => _menyimpan = false);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal menyimpan: $e'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pegangan(),
              const SizedBox(height: 16),
              Text('Tabungan Baru', style: AppTheme.judul(fontSize: 24)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nama,
                autofocus: true,
                maxLength: 30,
                textCapitalization: TextCapitalization.sentences,
                decoration: AppTheme.input('Nama tabungan',
                    icon: Icons.savings_outlined, hint: 'mis. Laptop baru'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Nama tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _target,
                keyboardType: TextInputType.number,
                inputFormatters: [RibuanInputFormatter()],
                decoration: AppTheme.input('Target (opsional)',
                    prefixText: 'Rp ',
                    hint: 'kosongkan jika tanpa target'),
              ),
              const SizedBox(height: 16),
              Text('Ikon', style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in ikonTabunganPilihan.entries)
                    ChoiceChip(
                      showCheckmark: false,
                      label: Icon(e.value,
                          size: 22,
                          color: _ikon == e.key
                              ? AppColors.onSoft
                              : AppColors.textMuted),
                      selected: _ikon == e.key,
                      selectedColor: AppColors.soft,
                      side: BorderSide(
                          color: _ikon == e.key
                              ? AppColors.accent
                              : AppColors.border),
                      onSelected: (_) => setState(() => _ikon = e.key),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _menyimpan ? null : _simpan,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: _menyimpan
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Buat Tabungan',
                        style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================== SETOR / TARIK =====================

/// Form setor / tarik pada satu tabungan. Mengembalikan true jika tersimpan.
Future<bool> bukaFormSetoran(
  BuildContext context, {
  required Tabungan tabungan,
  JenisSetoran jenis = JenisSetoran.setor,
}) async {
  final hasil = await _bukaSheet<bool>(
      context, (_) => _FormSetoran(tabungan: tabungan, jenisAwal: jenis));
  return hasil ?? false;
}

class _FormSetoran extends StatefulWidget {
  final Tabungan tabungan;
  final JenisSetoran jenisAwal;
  const _FormSetoran({required this.tabungan, required this.jenisAwal});

  @override
  State<_FormSetoran> createState() => _FormSetoranState();
}

class _FormSetoranState extends State<_FormSetoran> {
  final _formKey = GlobalKey<FormState>();
  final _jumlah = TextEditingController();
  final _catatan = TextEditingController();
  late JenisSetoran _jenis;
  late DateTime _tanggal;
  double? _saldoBebas;
  bool _menyimpan = false;

  bool get _setor => _jenis == JenisSetoran.setor;
  Color get _warna => _setor ? AppColors.income : AppColors.accent;
  int get _nilai => parseRibuan(_jumlah.text);

  @override
  void initState() {
    super.initState();
    _jenis = widget.jenisAwal;
    final now = DateTime.now();
    _tanggal = DateTime(now.year, now.month, now.day);
    _muatSaldoBebas();
  }

  Future<void> _muatSaldoBebas() async {
    try {
      final db = DatabaseHelper.instance;
      final id = AuthService.instance.idAdmin;
      final masuk = await db.total('pemasukan', id);
      final keluar = await db.total('pengeluaran', id);
      final tabungan = await db.totalTabungan(id);
      if (mounted) setState(() => _saldoBebas = masuk - keluar - tabungan);
    } catch (_) {
      // Saldo hanya info tambahan; form tetap bisa dipakai.
    }
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _catatan.dispose();
    super.dispose();
  }

  /// Mengisi jumlah dan menaruh kursor di ujung kanan.
  void _isiJumlah(int nilai) {
    final teks = formatAngka(nilai);
    _jumlah.value = TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
    setState(() {});
  }

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _tanggal = d);
  }

  String? _validasi(String? v) {
    final n = parseRibuan(v ?? '');
    if (n <= 0) return 'Jumlah harus lebih dari 0';
    if (_setor) {
      final saldo = _saldoBebas;
      if (saldo != null && n > saldo) return 'Melebihi saldo bebas';
    } else if (n > widget.tabungan.terkumpul) {
      return 'Melebihi isi tabungan';
    }
    return null;
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final s = SetoranTabungan(
      idTabungan: widget.tabungan.id,
      jenis: _jenis,
      tanggal: _tanggal,
      jumlah: _nilai.toDouble(),
      catatan: _catatan.text.trim(),
    );

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await DatabaseHelper.instance
          .tambahSetoran(s, AuthService.instance.idAdmin);
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text(_setor
            ? '${formatRupiah(s.jumlah)} masuk ke "${widget.tabungan.nama}".'
            : '${formatRupiah(s.jumlah)} ditarik dari "${widget.tabungan.nama}".'),
      ));
    } catch (e) {
      if (mounted) setState(() => _menyimpan = false);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal menyimpan: $e'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Info sisa setelah transaksi ini.
    final double? awal = _setor ? _saldoBebas : widget.tabungan.terkumpul;
    final double? sisa =
        awal == null ? null : (_setor ? awal - _nilai : awal - _nilai);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pegangan(),
              const SizedBox(height: 16),
              Text(widget.tabungan.nama, style: AppTheme.judul(fontSize: 24)),
              const SizedBox(height: 14),
              SegmentedButton<JenisSetoran>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: JenisSetoran.setor, label: Text('Setor')),
                  ButtonSegment(value: JenisSetoran.tarik, label: Text('Tarik')),
                ],
                selected: {_jenis},
                onSelectionChanged: (s) => setState(() => _jenis = s.first),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _jumlah,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [RibuanInputFormatter()],
                textAlign: TextAlign.center,
                onChanged: (_) => setState(() {}),
                style: AppTheme.judul(fontSize: 40, color: _warna),
                decoration: AppTheme.input('Jumlah (Rp)', hint: '0').copyWith(
                  floatingLabelAlignment: FloatingLabelAlignment.center,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                ),
                validator: _validasi,
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in const [10000, 50000, 100000, 500000])
                    ActionChip(
                      label: Text('+${formatRingkas(n)}'),
                      onPressed: () => _isiJumlah(_nilai + n),
                    ),
                  ActionChip(
                    tooltip: 'Kosongkan jumlah',
                    label: const Icon(Icons.backspace_outlined, size: 17),
                    onPressed: () {
                      _jumlah.clear();
                      setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Dampak ke saldo bebas / isi tabungan
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _setor
                          ? 'Saldo bebas: ${awal == null ? '...' : formatRupiah(awal)}'
                          : 'Isi tabungan: ${formatRupiah(widget.tabungan.terkumpul)}',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                  if (sisa != null && _nilai > 0)
                    Text('Sisa ${formatRupiah(sisa)}',
                        style: TextStyle(
                            color: sisa < 0
                                ? AppColors.expense
                                : AppColors.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 16),

              InkWell(
                onTap: _pilihTanggal,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration:
                      AppTheme.input('Tanggal', icon: Icons.calendar_today),
                  child: Text(tanggalTampil(_tanggal)),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _catatan,
                textCapitalization: TextCapitalization.sentences,
                decoration: AppTheme.input('Catatan (opsional)',
                    icon: Icons.notes, hint: 'mis. Sisa gaji'),
              ),
              const SizedBox(height: 24),

              FilledButton(
                onPressed: _menyimpan ? null : _simpan,
                style: FilledButton.styleFrom(
                  backgroundColor: _warna,
                  foregroundColor: AppColors.teksDi(_warna),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: _menyimpan
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_setor ? 'Simpan Setoran' : 'Simpan Penarikan',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================== SETOR CEPAT =====================

/// Dari halaman Catat: pilih tabungan, lalu langsung isi setoran.
/// Jika belum ada tabungan, langsung membuka form tabungan baru.
/// Mengembalikan true jika ada data yang berubah.
Future<bool> bukaSetorCepat(BuildContext context) async {
  final daftar = await DatabaseHelper.instance
      .daftarTabungan(AuthService.instance.idAdmin);
  if (!context.mounted) return false;

  if (daftar.isEmpty) {
    return bukaFormTabunganBaru(context);
  }

  final pilih = await _bukaSheet<Object>(
    context,
    (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _pegangan(),
            const SizedBox(height: 16),
            Text('Setor ke mana?', style: AppTheme.judul(fontSize: 22)),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final t in daftar)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: AppColors.soft,
                        child: Icon(ikonTabungan(t.ikon),
                            color: AppColors.onSoft, size: 21),
                      ),
                      title: Text(t.nama,
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          t.adaTarget
                              ? '${formatRupiah(t.terkumpul)} dari ${formatRupiah(t.target!)}'
                              : formatRupiah(t.terkumpul),
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12)),
                      onTap: () => Navigator.pop(ctx, t),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.field,
                      child: Icon(Icons.add, color: AppColors.text),
                    ),
                    title: const Text('Tabungan baru',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () => Navigator.pop(ctx, 'baru'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  if (pilih == null || !context.mounted) return false;
  if (pilih is Tabungan) {
    return bukaFormSetoran(context, tabungan: pilih);
  }
  return bukaFormTabunganBaru(context);
}
