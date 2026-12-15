import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../db/database_helper.dart';
import '../db/produk.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'produk_widgets.dart';

/// Batas ukuran foto produk (disimpan di database, jadi dijaga agar kecil).
const int _batasGambar = 4 * 1024 * 1024;

/// Membuka form produk sebagai bottom sheet.
/// [produk] null = produk baru, terisi = ubah produk.
/// Mengembalikan true jika data tersimpan.
Future<bool> bukaFormProduk(BuildContext context, {Produk? produk}) async {
  final hasil = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _FormProduk(produk: produk),
  );
  return hasil ?? false;
}

/// Membuka dialog "Tambah stok" (barang masuk / restock) untuk satu produk.
/// Mengembalikan true jika stok bertambah.
Future<bool> bukaTambahStok(BuildContext context, Produk produk) async {
  final messenger = ScaffoldMessenger.of(context);
  final jumlah = await showDialog<int>(
    context: context,
    builder: (_) => _DialogStok(produk: produk),
  );
  if (jumlah == null || jumlah <= 0) return false;

  try {
    await DatabaseHelper.instance
        .tambahStok(produk.id!, jumlah, AuthService.instance.idAdmin);
    messenger.showSnackBar(SnackBar(
      backgroundColor: Colors.green.shade700,
      content: Text('Stok ${produk.nama} bertambah $jumlah '
          '(jadi ${produk.stok + jumlah}).'),
    ));
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      backgroundColor: Colors.red.shade700,
      content: Text('Gagal menambah stok: $e'),
    ));
    return false;
  }
}

// ===================== FORM PRODUK =====================

class _FormProduk extends StatefulWidget {
  final Produk? produk;
  const _FormProduk({this.produk});

  @override
  State<_FormProduk> createState() => _FormProdukState();
}

class _FormProdukState extends State<_FormProduk> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _nama;
  late final TextEditingController _harga;
  late final TextEditingController _stok;
  Uint8List? _gambar;
  bool _menyimpan = false;

  bool get _ubah => widget.produk != null;

  int get _stokAngka => int.tryParse(_stok.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    final p = widget.produk;
    _nama = TextEditingController(text: p?.nama ?? '');
    _harga = TextEditingController(text: p == null ? '' : formatAngka(p.harga));
    _stok = TextEditingController(text: p == null ? '' : p.stok.toString());
    _gambar = p?.gambar;
  }

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    _stok.dispose();
    super.dispose();
  }

  Future<void> _pilihGambar() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > _batasGambar) {
        messenger.showSnackBar(const SnackBar(
            content: Text('Foto terlalu besar. Pilih foto di bawah 4 MB.')));
        return;
      }
      if (mounted) setState(() => _gambar = bytes);
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal memilih foto: $e'),
      ));
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final p = Produk(
      id: widget.produk?.id,
      nama: _nama.text.trim(),
      harga: parseRibuan(_harga.text),
      stok: _stokAngka,
      gambar: _gambar,
    );

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      final db = DatabaseHelper.instance;
      final id = AuthService.instance.idAdmin;
      if (_ubah) {
        await db.ubahProduk(p, id);
      } else {
        await db.tambahProduk(p, id);
      }
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.green.shade700,
        content: Text(_ubah
            ? 'Produk "${p.nama}" diperbarui.'
            : 'Produk "${p.nama}" ditambahkan.'),
      ));
    } catch (e) {
      if (mounted) setState(() => _menyimpan = false);
      messenger.showSnackBar(SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text('Gagal menyimpan produk: $e'),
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
              Text(_ubah ? 'Ubah Produk' : 'Produk Baru',
                  style: AppTheme.judul(fontSize: 24)),
              const SizedBox(height: 18),

              // Foto produk
              InkWell(
                onTap: _pilihGambar,
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 150,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GambarProduk(bytes: _gambar, radius: 22),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          margin: const EdgeInsets.all(10),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.photo_camera_outlined,
                                  color: Colors.white, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                  _gambar == null
                                      ? 'Pilih foto produk'
                                      : 'Ganti foto',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_gambar != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _gambar = null),
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.expense,
                        visualDensity: VisualDensity.compact),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus foto'),
                  ),
                )
              else
                const SizedBox(height: 14),

              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.sentences,
                decoration: AppTheme.input('Nama produk / jasa',
                    icon: Icons.sell_outlined, hint: 'mis. Kaos polos'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Nama tidak boleh kosong'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _harga,
                keyboardType: TextInputType.number,
                inputFormatters: [RibuanInputFormatter()],
                decoration: AppTheme.input('Harga jual', prefixText: 'Rp '),
                validator: (v) => parseRibuan(v ?? '') <= 0
                    ? 'Harga harus lebih dari 0'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _stok,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (_) => setState(() {}),
                decoration: AppTheme.input(_ubah ? 'Stok' : 'Stok awal',
                    icon: Icons.inventory_2_outlined, hint: 'mis. 20'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Isi jumlah stok (boleh 0)'
                    : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Status stok: ',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                  LencanaStok(Produk(
                      nama: '', harga: 0, stok: _stokAngka)),
                ],
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _menyimpan ? null : _simpan,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: _menyimpan
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_ubah ? 'Simpan Perubahan' : 'Tambah Produk',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================== DIALOG TAMBAH STOK =====================

class _DialogStok extends StatefulWidget {
  final Produk produk;
  const _DialogStok({required this.produk});

  @override
  State<_DialogStok> createState() => _DialogStokState();
}

class _DialogStokState extends State<_DialogStok> {
  final _jumlah = TextEditingController();

  int get _tambah => int.tryParse(_jumlah.text.trim()) ?? 0;

  @override
  void dispose() {
    _jumlah.dispose();
    super.dispose();
  }

  void _tambahCepat(int n) {
    setState(() => _jumlah.text = (_tambah + n).toString());
    _jumlah.selection = TextSelection.collapsed(offset: _jumlah.text.length);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.produk;
    return AlertDialog(
      title: const Text('Tambah stok'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Stok sekarang: ${p.stok}',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 16),
          TextField(
            controller: _jumlah,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_tambah > 0) Navigator.pop(context, _tambah);
            },
            decoration: AppTheme.input('Jumlah barang masuk',
                icon: Icons.add_box_outlined, hint: 'mis. 10'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final n in const [5, 10, 20, 50])
                ActionChip(
                  label: Text('+$n'),
                  onPressed: () => _tambahCepat(n),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _tambah > 0
                ? 'Stok menjadi ${p.stok + _tambah}'
                : 'Isi jumlah yang ingin ditambahkan.',
            style: TextStyle(
                color: _tambah > 0 ? AppColors.income : AppColors.textMuted,
                fontWeight: FontWeight.w700,
                fontSize: 13),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _tambah > 0 ? () => Navigator.pop(context, _tambah) : null,
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
