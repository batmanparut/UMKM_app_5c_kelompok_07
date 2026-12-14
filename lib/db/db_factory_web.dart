import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

DatabaseFactory pilihDatabaseFactory() => databaseFactoryFfiWeb;

Future<String> folderDatabase(DatabaseFactory factory) =>
    factory.getDatabasesPath();
