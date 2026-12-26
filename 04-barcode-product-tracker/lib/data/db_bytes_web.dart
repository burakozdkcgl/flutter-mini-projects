import 'dart:typed_data';

import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Reads raw SQLite database bytes from browser IndexedDB on Web.
Future<Uint8List> readDbBytes(String dbPath) async {
  return databaseFactoryFfiWeb.readDatabaseBytes(dbPath);
}

/// Writes raw SQLite database bytes to browser IndexedDB on Web.
Future<void> writeDbBytes(String dbPath, Uint8List bytes) async {
  await databaseFactoryFfiWeb.writeDatabaseBytes(dbPath, bytes);
}
