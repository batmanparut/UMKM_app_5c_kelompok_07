import 'dart:convert';

import 'package:excel/excel.dart';

import '../db/transaksi.dart';
import 'format.dart';

/// Membuat isi file CSV dan Excel dari daftar transaksi.
class Ekspor {
  Ekspor._();

  static const _kepala = ['Tanggal', 'Jenis', 'Kategori', 'Catatan', 'Jumlah'];

  /// Urut dari yang paling lama ke terbaru (enak dibaca di spreadsheet).
  static List<Transaksi> urut(List<Transaksi> data) {
    final salinan = [...data];
    salinan.sort((a, b) {
      final c = a.tanggal.compareTo(b.tanggal);
      return c != 0 ? c : (a.id ?? 0).compareTo(b.id ?? 0);
    });
    return salinan;
  }

  static String _jenis(Transaksi t) =>
      t.isPemasukan ? 'Pemasukan' : 'Pengeluaran';

  static int _jumlah(Transaksi t) => t.jumlah.round();

  /// Catatan sesuai yang diketik pengguna. Data lama yang catatannya diisi
  /// otomatis dengan nama kategori ditampilkan kosong.
  static String _catatan(Transaksi t) {
    final c = t.deskripsi.trim();
    return c == t.kategori ? '' : c;
  }

  // ===================== CSV =====================

  /// Pemisah titik koma (;) dan BOM UTF-8 agar langsung rapi saat dibuka di
  /// Excel dengan pengaturan regional Indonesia.
  static List<int> csv(List<Transaksi> data) {
    final b = StringBuffer('﻿');
    b.write('${_kepala.join(';')}\r\n');
    for (final t in urut(data)) {
      b.write([
        tanggalDb(t.tanggal),
        _jenis(t),
        _sel(t.kategori),
        _sel(_catatan(t)),
        _jumlah(t).toString(),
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

  /// File .xlsx berisi lembar "Transaksi" dan lembar "Ringkasan".
  static List<int> excel(List<Transaksi> data, {required String periode}) {
    final urutan = urut(data);
    final xl = Excel.createExcel();
    xl.rename('Sheet1', 'Transaksi');

    final kepalaGaya = CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.fromHexString('#5FC9B4'),
      fontColorHex: ExcelColor.fromHexString('#062019'),
    );
    final tebal = CellStyle(bold: true);

    // ---------- Lembar Transaksi ----------
    final sheet = xl['Transaksi'];
    sheet.appendRow(_kepala.map((e) => TextCellValue(e)).toList());
    for (var i = 0; i < _kepala.length; i++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
          .cellStyle = kepalaGaya;
    }
    for (final t in urutan) {
      sheet.appendRow([
        TextCellValue(tanggalDb(t.tanggal)),
        TextCellValue(_jenis(t)),
        TextCellValue(t.kategori),
        TextCellValue(_catatan(t)),
        IntCellValue(_jumlah(t)),
      ]);
    }
    const lebar = [13.0, 14.0, 16.0, 32.0, 16.0];
    for (var i = 0; i < lebar.length; i++) {
      sheet.setColumnWidth(i, lebar[i]);
    }

    // ---------- Lembar Ringkasan ----------
    var masuk = 0, keluar = 0;
    final perKategori = <String, int>{};
    for (final t in urutan) {
      if (t.isPemasukan) {
        masuk += _jumlah(t);
      } else {
        keluar += _jumlah(t);
        perKategori[t.kategori] = (perKategori[t.kategori] ?? 0) + _jumlah(t);
      }
    }

    final ring = xl['Ringkasan'];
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

    baris('Laporan', TextCellValue('Arus - Riwayat Transaksi'), tebalkan: true);
    baris('Periode', TextCellValue(periode));
    baris('Dibuat pada', TextCellValue(tanggalTampil(DateTime.now())));
    ring.appendRow([TextCellValue('')]);
    baris('Jumlah transaksi', IntCellValue(urutan.length));
    baris('Total pemasukan', IntCellValue(masuk));
    baris('Total pengeluaran', IntCellValue(keluar));
    baris('Selisih', IntCellValue(masuk - keluar), tebalkan: true);

    if (perKategori.isNotEmpty) {
      ring.appendRow([TextCellValue('')]);
      ring.appendRow([TextCellValue('Pengeluaran per kategori')]);
      ring
          .cell(CellIndex.indexByColumnRow(
              columnIndex: 0, rowIndex: ring.maxRows - 1))
          .cellStyle = kepalaGaya;
      final urutKategori = perKategori.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (final e in urutKategori) {
        baris(e.key, IntCellValue(e.value));
      }
    }
    ring.setColumnWidth(0, 28);
    ring.setColumnWidth(1, 28);

    final bytes = xl.encode();
    if (bytes == null) throw StateError('Gagal membuat file Excel.');
    return bytes;
  }
}
