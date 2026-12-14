import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Mengembalikan pesan hasil untuk ditampilkan ke pengguna.
Future<String> simpanFile({
  required String nama,
  required List<int> bytes,
  required String mime,
}) async {
  final blob = web.Blob(
    [Uint8List.fromList(bytes).toJS].toJS,
    web.BlobPropertyBag(type: mime),
  );
  final url = web.URL.createObjectURL(blob);

  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = nama;
  web.document.body!.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);

  return 'File $nama diunduh (cek folder Downloads browser).';
}
