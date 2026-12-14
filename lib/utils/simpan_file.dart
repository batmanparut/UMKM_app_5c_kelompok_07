// Menyimpan file hasil ekspor sesuai platform:
// - Chrome/Edge (web)   -> unduhan browser
// - Windows/Linux/macOS -> folder Downloads
// - Android / iOS       -> menu bagikan/simpan bawaan HP
export 'simpan_file_io.dart' if (dart.library.js_interop) 'simpan_file_web.dart';
