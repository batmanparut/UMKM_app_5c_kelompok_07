import 'dart:convert';

import 'package:excel/excel.dart';

import '../db/transaksi_usaha.dart';
import 'format.dart';

/// Membuat isi file CSV dan Excel dari catatan USAHA.
/// Terpisah dari ekspor.dart (keuangan pribadi) agar kedua laporan tidak
/// pernah tercampur.
class EksporUsaha {
  EksporUsaha._();

  static const _kepala = [
    'Tanggal',
    'Jenis',
    'Item',
    'Kategori',
    'Qty',
    'Harga satuan',
    'Total',
    'Catatan',
  ];

  /// Urut dari yang paling lama ke terbaru (enak dibaca di spreadsheet).
  static List<TransaksiUsaha> urut(List<TransaksiUsaha> data) {
    final salinan = [...data];
    salinan.sort((a, b) {
      final c = a.tanggal.compareTo(b.tanggal);
      return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
    });
    return salinan;
  }

  static String _jenis(TransaksiUsaha t) =>
      t.isPenjualan ? 'Penjualan' : 'Biaya';

  // ===================== CSV =====================

  /// Pemisah titik koma (;) dan BOM UTF-8, sama seperti CSV pribadi, agar
  /// langsung rapi saat dibuka di Excel dengan pengaturan regional Indonesia.
  static List<int> csv(List<TransaksiUsaha> data) {
    final b = StringBuffer('\uFEFF');
    b.write('${_kepala.join(';')}\r\n');
    for (final t in urut(data)) {
      b.write([
        tanggalDb(t.tanggal),
        _jenis(t),
        _sel(t.item),
        _sel(t.kategori),
        formatQty(t.qty),
        t.hargaSatuan.round().toString(),
        t.total.round().toString(),
        _sel(t.catatan),
      ].join(';'));
      b.write('\r\n');
    }
    return utf8.encode(b.toString());
  }

  /// Memberi tanda kutip bila perlu, dan menetralkan teks yang diawali
  /// karakter rumus (= + - @) agar tidak dijalankan sebagai rumus di Excel.
  static String _sel(String teks) {
    var s = teks.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (s.isNotEmpty && '=+-@\t'.contains(s[0])) s = "'$s";
    if (s.contains(';') || s.contains('"')) {
      s = '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  // ===================== EXCEL =====================

  /// File .xlsx berisi lembar "Transaksi Usaha" dan lembar "Laba Rugi".
  static List<int> excel(List<TransaksiUsaha> data, {required String periode}) {
    final urutan = urut(data);
    final xl = Excel.createExcel();
    xl.rename('Sheet1', 'Transaksi Usaha');

    final kepalaGaya = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#CCF54A'),
      fontColorHex: ExcelColor.fromHexString('#0B1030'),
    );
    final tebal = CellStyle(bold: true);

    // ---------- Lembar Transaksi Usaha ----------
    final sheet = xl['Transaksi Usaha'];
    sheet.appendRow(_kepala.map((e) => TextCellValue(e)).toList());
    for (var i = 0; i < _kepala.length; i++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .cellStyle = kepalaGaya;
    }
    for (final t in urutan) {
      final CellValue qtySel = t.qty == t.qty.roundToDouble()
          ? IntCellValue(t.qty.round())
          : TextCellValue(formatQty(t.qty));
      sheet.appendRow([
        TextCellValue(tanggalDb(t.tanggal)),
        TextCellValue(_jenis(t)),
        TextCellValue(t.item),
        TextCellValue(t.kategori),
        qtySel,
        IntCellValue(t.hargaSatuan.round()),
        IntCellValue(t.total.round()),
        TextCellValue(t.catatan),
      ]);
    }
    const lebar = [13.0, 12.0, 28.0, 16.0, 8.0, 16.0, 16.0, 30.0];
    for (var i = 0; i < lebar.length; i++) {
      sheet.setColumnWidth(i, lebar[i]);
    }

    // ---------- Lembar Laba Rugi ----------
    var omzet = 0, biaya = 0;
    final biayaPerKategori = <String, int>{};
    final penjualanPerItem = <String, int>{};
    for (final t in urutan) {
      final total = t.total.round();
      if (t.isPenjualan) {
        omzet += total;
        penjualanPerItem[t.item] = (penjualanPerItem[t.item] ?? 0) + total;
      } else {
        biaya += total;
        biayaPerKategori[t.kategori] =
            (biayaPerKategori[t.kategori] ?? 0) + total;
      }
    }

    final ring = xl['Laba Rugi'];
    void baris(String label, CellValue nilai, {bool tebalkan = false}) {
      ring.appendRow([TextCellValue(label), nilai]);
      if (tebalkan) {
        final r = ring.maxRows - 1;
        ring.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r))
            .cellStyle = tebal;
        ring.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r))
            .cellStyle = tebal;
      }
    }

    void judulBagian(String teks) {
      ring.appendRow([TextCellValue('')]);
      ring.appendRow([TextCellValue(teks)]);
      ring
          .cell(CellIndex.indexByColumnRow(
              columnIndex: 0, rowIndex: ring.maxRows - 1))
          .cellStyle = kepalaGaya;
    }

    baris('Laporan', TextCellValue('Arus - Laporan Usaha'), tebalkan: true);
    baris('Periode', TextCellValue(periode));
    baris('Dibuat pada', TextCellValue(tanggalTampil(DateTime.now())));
    ring.appendRow([TextCellValue('')]);
    baris('Jumlah transaksi', IntCellValue(urutan.length));
    baris('Total penjualan (omzet)', IntCellValue(omzet));
    baris('Total biaya', IntCellValue(biaya));
    baris('Laba', IntCellValue(omzet - biaya), tebalkan: true);

    if (biayaPerKategori.isNotEmpty) {
      judulBagian('Biaya per kategori');
      final urutKategori = biayaPerKategori.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final e in urutKategori) {
        baris(e.key, IntCellValue(e.value));
      }
    }

    if (penjualanPerItem.isNotEmpty) {
      judulBagian('Penjualan terbesar per item');
      final urutItem = penjualanPerItem.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final e in urutItem.take(10)) {
        baris(e.key, IntCellValue(e.value));
      }
    }

    ring.setColumnWidth(0, 30);
    ring.setColumnWidth(1, 28);

    final bytes = xl.encode();
    if (bytes == null) throw StateError('Gagal membuat file Excel.');
    return bytes;
  }
}
