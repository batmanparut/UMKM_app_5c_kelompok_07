import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../db/transaksi.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'common.dart';

/// Membuka form tambah/ubah transaksi sebagai bottom sheet.
/// Mengembalikan true jika data tersimpan.
Future<bool> bukaFormTransaksi(
  BuildContext context, {
  JenisTransaksi jenis = JenisTransaksi.pemasukan,
  Transaksi? edit,
}) async {
  final hasil = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _TransaksiForm(jenis: edit?.jenis ?? jenis, edit: edit),
  );
  return hasil ?? false;
}

class _TransaksiForm extends StatefulWidget {
  final JenisTransaksi jenis;
  final Transaksi? edit;
  const _TransaksiForm({required this.jenis, this.edit});

  @override
  State<_TransaksiForm> createState() => _TransaksiFormState();
}

class _TransaksiFormState extends State<_TransaksiForm> {
  final _formKey = GlobalKey<FormState>();
  final _jumlah = TextEditingController();
  final _catatan = TextEditingController();
  late DateTime _tanggal;
  late String _kategori;
  late List<String> _daftarKategori;
  bool _memuatKategori = true;
  bool _modeHapus = false;
  final Set<String> _pilihanHapus = {};
  bool _menyimpan = false;

  bool get _isPemasukan => widget.jenis == JenisTransaksi.pemasukan;
  Color get _warna => _isPemasukan ? AppColors.income : AppColors.expense;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    final now = DateTime.now();
    _tanggal = e?.tanggal ?? DateTime(now.year, now.month, now.day);
    _daftarKategori = [
      ...(_isPemasukan ? kategoriPemasukan : kategoriPengeluaran)
    ];
    _kategori = e?.kategori ?? _daftarKategori.first;
    if (!_daftarKategori.contains(_kategori)) _kategori = 'Lainnya';
    if (e != null) {
      _jumlah.text = formatAngka(e.jumlah);
      _catatan.text = e.deskripsi == e.kategori ? '' : e.deskripsi;
    }
    _muatKategori();
  }

  Future<void> _muatKategori({String? pilih}) async {
    try {
      final list = await DatabaseHelper.instance
          .daftarKategori(AuthService.instance.idAdmin, widget.jenis);
      if (!mounted) return;
      setState(() {
        _daftarKategori = list;
        _memuatKategori = false;
        if (pilih != null && list.contains(pilih)) {
          _kategori = pilih;
        } else if (!list.contains(_kategori)) {
          _kategori = list.contains('Lainnya')
              ? 'Lainnya'
              : (list.isNotEmpty ? list.first : 'Lainnya');
        }
      });
    } catch (_) {
      if (mounted) setState(() => _memuatKategori = false);
    }
  }

  Future<void> _tambahKategoriDialog() async {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final nama = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tambah ${_isPemasukan ? 'Sumber' : 'Kategori'}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            maxLength: 30,
            decoration: AppTheme.input(
              'Nama ${_isPemasukan ? 'sumber' : 'kategori'}',
              icon: Icons.label_outline,
              hint: _isPemasukan ? 'mis. Dividen' : 'mis. Kopi',
            ),
            validator: (v) {
              final teks = (v ?? '').trim();
              if (teks.isEmpty) return 'Nama tidak boleh kosong';
              final sudahAda = _daftarKategori
                  .any((k) => k.toLowerCase() == teks.toLowerCase());
              if (sudahAda) return 'Sudah ada di daftar';
              return null;
            },
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, ctrl.text.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, ctrl.text.trim());
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (nama == null || !mounted) return;

    try {
      await DatabaseHelper.instance
          .tambahKategori(AuthService.instance.idAdmin, widget.jenis, nama);
      await _muatKategori(pilih: nama);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Gagal menambah kategori: $e'),
        ),
      );
    }
  }

  Future<void> _hapusKategoriTerpilih() async {
    if (_pilihanHapus.isEmpty) return;
    final jumlah = _pilihanHapus.length;
    final target = _pilihanHapus.toList();
    try {
      await DatabaseHelper.instance
          .hapusKategori(AuthService.instance.idAdmin, widget.jenis, target);
      if (!mounted) return;
      setState(() {
        _modeHapus = false;
        _pilihanHapus.clear();
      });
      await _muatKategori();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$jumlah kategori dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Gagal menghapus kategori: $e'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _catatan.dispose();
    super.dispose();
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

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final catatan = _catatan.text.trim();
    final t = Transaksi(
      id: widget.edit?.id,
      jenis: widget.jenis,
      tanggal: _tanggal,
      kategori: _kategori,
      // Kosong bila pengguna tidak menulis catatan.
      deskripsi: catatan,
      jumlah: parseRibuan(_jumlah.text).toDouble(),
    );

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final db = DatabaseHelper.instance;
      final idAdmin = AuthService.instance.idAdmin;
      if (widget.edit == null) {
        await db.tambahTransaksi(t, idAdmin);
      } else {
        await db.ubahTransaksi(t, idAdmin);
      }
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text(
            '${_isPemasukan ? 'Pemasukan' : 'Pengeluaran'} ${formatRupiah(t.jumlah)} '
            '${widget.edit == null ? 'berhasil ditambahkan' : 'berhasil diperbarui'}.'),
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
    final judul = '${widget.edit == null ? 'Tambah' : 'Ubah'} '
        '${_isPemasukan ? 'Pemasukan' : 'Pengeluaran'}';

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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text(judul,
                  style: AppTheme.judul(fontSize: 24)),
              const SizedBox(height: 20),

              // Jumlah
              TextFormField(
                controller: _jumlah,
                autofocus: widget.edit == null,
                keyboardType: TextInputType.number,
                inputFormatters: [RibuanInputFormatter()],
                textAlign: TextAlign.center,
                style: AppTheme.judul(fontSize: 40, color: _warna),
                decoration: AppTheme.input('Jumlah (Rp)', hint: '0').copyWith(
                  floatingLabelAlignment: FloatingLabelAlignment.center,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 22),
                ),
                validator: (v) => parseRibuan(v ?? '') <= 0
                    ? 'Jumlah harus lebih dari 0'
                    : null,
              ),
              const SizedBox(height: 10),

              // Tambah nominal cepat
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in const [10000, 50000, 100000, 500000])
                    ActionChip(
                      label: Text('+${formatRingkas(n)}'),
                      onPressed: () => _jumlah.text =
                          formatAngka(parseRibuan(_jumlah.text) + n),
                    ),
                  ActionChip(
                    tooltip: 'Kosongkan jumlah',
                    label: const Icon(Icons.backspace_outlined, size: 17),
                    onPressed: () => _jumlah.clear(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Tanggal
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

              // Kategori
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _modeHapus
                          ? 'Pilih ${_isPemasukan ? 'sumber' : 'kategori'} untuk dihapus'
                          : (_isPemasukan ? 'Sumber' : 'Kategori'),
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                  if (!_modeHapus) ...[
                    if (_daftarKategori.any((k) => k != 'Lainnya'))
                      TextButton.icon(
                        onPressed: _memuatKategori
                            ? null
                            : () => setState(() {
                                  _modeHapus = true;
                                  _pilihanHapus.clear();
                                }),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.expense,
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Hapus'),
                      ),
                  ] else ...[
                    TextButton(
                      onPressed: () => setState(() {
                        _modeHapus = false;
                        _pilihanHapus.clear();
                      }),
                      style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 4),
                    FilledButton.icon(
                      onPressed: _pilihanHapus.isEmpty
                          ? null
                          : _hapusKategoriTerpilih,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.expense,
                        foregroundColor: AppColors.teksDi(AppColors.expense),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 16),
                      label: Text('Hapus (${_pilihanHapus.length})'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (_memuatKategori)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in _daftarKategori)
                      if (_modeHapus)
                        FilterChip(
                          label: Text(k),
                          selected: _pilihanHapus.contains(k),
                          selectedColor: AppColors.expense.withAlpha(60),
                          checkmarkColor: AppColors.expense,
                          onSelected: k == 'Lainnya'
                              ? null
                              : (dipilih) => setState(() {
                                    if (dipilih) {
                                      _pilihanHapus.add(k);
                                    } else {
                                      _pilihanHapus.remove(k);
                                    }
                                  }),
                        )
                      else
                        ChoiceChip(
                          avatar: Icon(ikonKategori(k), size: 18, color: _warna),
                          showCheckmark: false,
                          label: Text(k),
                          selected: _kategori == k,
                          selectedColor: _warna.withAlpha(60),
                          side: BorderSide(
                              color: _kategori == k
                                  ? _warna
                                  : AppColors.border),
                          onSelected: (_) => setState(() => _kategori = k),
                        ),
                    if (!_modeHapus)
                      ActionChip(
                        avatar: Icon(Icons.add, size: 18, color: _warna),
                        label: const Text('Tambah'),
                        onPressed: _tambahKategoriDialog,
                      ),
                  ],
                ),
              const SizedBox(height: 16),

              // Catatan
              TextFormField(
                controller: _catatan,
                textCapitalization: TextCapitalization.sentences,
                decoration: AppTheme.input('Catatan (opsional)',
                    icon: Icons.notes, hint: 'mis. Makan siang kantor'),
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
                    : Text('Simpan ${_isPemasukan ? 'Pemasukan' : 'Pengeluaran'}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
