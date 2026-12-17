// Memilih implementasi database sesuai platform.
// - Android/iOS : sqflite bawaan (tidak perlu inisialisasi)
// - Windows/Linux/macOS : sqflite_common_ffi
// - Web : sqflite_common_ffi_web (butuh sqlite3.wasm di folder web/)
export 'db_factory_stub.dart'
    if (dart.library.js_interop) 'db_factory_web.dart'
    if (dart.library.io) 'db_factory_io.dart';
