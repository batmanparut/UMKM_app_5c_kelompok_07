import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

DatabaseFactory pilihDatabaseFactory() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    ffi.sqfliteFfiInit();
    return ffi.databaseFactoryFfi;
  }
  return sqflite.databaseFactory;
}

/// Folder penyimpanan database.
/// Di komputer dipakai folder data aplikasi milik pengguna, sehingga data
/// tidak bergantung pada tempat aplikasi dijalankan.
Future<String> folderDatabase(DatabaseFactory factory) async {
  if (!(Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    return factory.getDatabasesPath();
  }
  final folder = await getApplicationSupportDirectory();
  await folder.create(recursive: true);

  // Pindahkan salinan data dari lokasi lama (sekali saja).
  final baru = File(p.join(folder.path, 'fintrack.db'));
  if (!await baru.exists()) {
    final lama =
        File(p.join(await factory.getDatabasesPath(), 'fintrack.db'));
    if (await lama.exists()) await lama.copy(baru.path);
  }
  return folder.path;
}
