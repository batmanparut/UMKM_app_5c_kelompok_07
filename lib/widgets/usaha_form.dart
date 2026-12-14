import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../db/transaksi_usaha.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';

/// Membuka form catat penjualan / biaya usaha sebagai bottom sheet.
/// Mengembalikan true jika data tersimpan.
Future<bool> bukaFormUsaha(
  BuildContext context, {
  required JenisUsaha jenis,
}) async {
  final hasil = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _UsahaForm(jenis: jenis),
  );
  return hasil ?? false;
}

/// "2,5" atau "2.5" -> 2.5. Kosong / salah format -> 0.
double _parseQty(String teks) =>
    double.tryParse(teks.trim().replaceAll(',', '.')) ?? 0;

class _UsahaForm extends StatefulWidget {
  final JenisUsaha jenis;
  const _UsahaForm({required this.jenis});

  @override
  State<_UsahaForm> createState() => _UsahaFormState();
}

class _UsahaFormState extends State<_UsahaForm> {
  final _formKey = GlobalKey<FormState>();
  final _item = TextEditingController();
  final _qty = TextEditingController(text: '1');
  final _harga = TextEditingController();
  final _catatan = TextEditingController();
  late DateTime _tanggal;
  late String _kategori;
  late List<String> _daftarKategori;
  bool _memuatKategori = true;
  bool _modeHapus = false;
  final Set<String> _pilihanHapus = {};
  bool _menyimpan = false;

  bool get _penjualan => widget.jenis == JenisUsaha.penjualan;
  Color get _warna => _penjualan ? AppColors.income : AppColors.expense;
  /// Penjualan memakai istilah "Sumber", biaya memakai "Kategori"
  /// (sama seperti pemasukan dan pengeluaran pribadi).
  String get _istilah => _penjualan ? 'sumber' : 'kategori';

  double get _total =>
      (_parseQty(_qty.text) * parseRibuan(_harga.text)).roundToDouble();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _tanggal = DateTime(now.year, now.month, now.day);
    _daftarKategori = [
      ...(_penjualan ? kategoriPenjualanUsaha : kategoriBiayaUsaha)
    ];
    _kategori = _daftarKategori.first;
    _muatKategori();
  }

  Future<void> _muatKategori({String? pilih}) async {
    try {
      final list = await DatabaseHelper.instance
          .daftarKategoriUsaha(AuthService.instance.idAdmin, widget.jenis);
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
        title: Text('Tambah ${_penjualan ? 'Sumber' : 'Kategori'}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            maxLength: 30,
            decoration: AppTheme.input(
              'Nama $_istilah',
              icon: Icons.label_outline,
              hint: _penjualan ? 'mis. Katering' : 'mis. Kemasan',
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
      await DatabaseHelper.instance.tambahKategoriUsaha(
          AuthService.instance.idAdmin, widget.jenis, nama);
      await _muatKategori(pilih: nama);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Gagal menambah $_istilah: $e'),
        ),
      );
    }
  }

  Future<void> _hapusKategoriTerpilih() async {
    if (_pilihanHapus.isEmpty) return;
    final jumlah = _pilihanHapus.length;
    final target = _pilihanHapus.toList();
    try {
      await DatabaseHelper.instance.hapusKategoriUsaha(
          AuthService.instance.idAdmin, widget.jenis, target);
      if (!mounted) return;
      setState(() {
        _modeHapus = false;
        _pilihanHapus.clear();
      });
      await _muatKategori();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$jumlah $_istilah dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          content: Text('Gagal menghapus $_istilah: $e'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _item.dispose();
    _qty.dispose();
    _harga.dispose();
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

    final t = TransaksiUsaha(
      jenis: widget.jenis,
      tanggal: _tanggal,
      item: _item.text.trim(),
      kategori: _kategori,
      qty: _parseQty(_qty.text),
      hargaSatuan: parseRibuan(_harga.text).toDouble(),
      catatan: _catatan.text.trim(),
    );

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await DatabaseHelper.instance
          .tambahUsaha(t, AuthService.instance.idAdmin);
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text(
            '${_penjualan ? 'Penjualan' : 'Biaya'} ${formatRupiah(t.total)} '
            'berhasil dicatat.'),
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
    final judul = _penjualan ? 'Catat Penjualan' : 'Catat Biaya Usaha';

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
              Text(judul, style: AppTheme.judul(fontSize: 24)),
              const SizedBox(height: 20),

              // Nama item
              TextFormField(
                controller: _item,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: AppTheme.input(
                  _penjualan ? 'Produk / jasa' : 'Barang / biaya',
                  icon: _penjualan
                      ? Icons.storefront_outlined
                      : Icons.inventory_2_outlined,
                  hint: _penjualan ? 'mis. Kaos polos' : 'mis. Kain katun',
                ),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Nama tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 14),

              // Qty + harga satuan
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: TextFormField(
                      controller: _qty,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      textAlign: TextAlign.center,
                      onChanged: (_) => setState(() {}),
                      decoration: AppTheme.input('Jumlah'),
                      validator: (v) => _parseQty(v ?? '') <= 0
                          ? 'Harus > 0'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _harga,
                      keyboardType: TextInputType.number,
                      inputFormatters: [RibuanInputFormatter()],
                      onChanged: (_) => setState(() {}),
                      decoration:
                          AppTheme.input('Harga satuan', prefixText: 'Rp '),
                      validator: (v) => parseRibuan(v ?? '') <= 0
                          ? 'Harga harus lebih dari 0'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Total otomatis
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: _warna.withAlpha(30),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Text('Total', style: TextStyle(color: AppColors.textMuted)),
                    const Spacer(),
                    Text(formatRupiah(_total),
                        style: AppTheme.judul(fontSize: 24, color: _warna)),
                  ],
                ),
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

              // Sumber (penjualan) / Kategori (biaya)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _modeHapus
                          ? 'Pilih $_istilah untuk dihapus'
                          : (_penjualan ? 'Sumber' : 'Kategori'),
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
                    icon: Icons.notes, hint: 'mis. Pembeli: Bu Rina'),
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
                    : Text(_penjualan ? 'Simpan Penjualan' : 'Simpan Biaya',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
