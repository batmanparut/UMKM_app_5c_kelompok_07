// Memilih mesin SQLite sesuai platform:
// - Android / iOS      -> sqflite (bawaan HP)
// - Windows/Linux/Mac  -> sqflite_common_ffi
// - Web (Chrome/Edge)  -> sqflite_common_ffi_web (disimpan di IndexedDB browser)
export 'db_factory_io.dart'
    if (dart.library.js_interop) 'db_factory_web.dart';
