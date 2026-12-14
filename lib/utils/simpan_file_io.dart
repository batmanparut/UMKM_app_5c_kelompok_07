import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Mengembalikan pesan hasil untuk ditampilkan ke pengguna.
Future<String> simpanFile({
  required String nama,
  required List<int> bytes,
  required String mime,
}) async {
  // ---- HP: tulis ke folder sementara, lalu buka menu bagikan/simpan ----
  if (Platform.isAndroid || Platform.isIOS) {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$nama');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: mime, name: nama)],
      subject: nama,
    );
    return 'Pilih tujuan (mis. Files, Drive, atau WhatsApp) untuk menyimpan $nama.';
  }

  // ---- PC: simpan ke folder Downloads ----
  final dir =
      await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
  final file = await _namaBebas(dir, nama);
  await file.writeAsBytes(bytes, flush: true);

  // Windows: tampilkan file di File Explorer (abaikan jika gagal).
  if (Platform.isWindows) {
    try {
      await Process.run('explorer.exe', ['/select,', file.path]);
    } catch (_) {}
  }
  return 'Tersimpan di ${file.path}';
}

/// Kalau nama sudah ada, tambahkan (2), (3), ... agar tidak menimpa file lama.
Future<File> _namaBebas(Directory dir, String nama) async {
  final sep = Platform.pathSeparator;
  var file = File('${dir.path}$sep$nama');
  if (!await file.exists()) return file;

  final titik = nama.lastIndexOf('.');
  final pangkal = titik < 0 ? nama : nama.substring(0, titik);
  final ekstensi = titik < 0 ? '' : nama.substring(titik);
  for (var i = 2; i < 1000; i++) {
    file = File('${dir.path}$sep$pangkal ($i)$ekstensi');
    if (!await file.exists()) return file;
  }
  return file;
}
