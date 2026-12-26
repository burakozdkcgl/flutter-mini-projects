import 'dart:io';
import 'dart:typed_data';

/// Reads raw SQLite database bytes from local disk on mobile/desktop.
Future<Uint8List> readDbBytes(String dbPath) async {
  return File(dbPath).readAsBytes();
}

/// Writes raw SQLite database bytes to local disk on mobile/desktop.
Future<void> writeDbBytes(String dbPath, Uint8List bytes) async {
  await File(dbPath).writeAsBytes(bytes, flush: true);
}
