import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart' as sqlite_open;
import 'package:sqlite3/sqlite3.dart';

/// The databases are encrypted with SQLite3 Multiple Ciphers. Flutter 3.19 (the
/// last release that runs on Windows 7) cannot compile it for us, so the build
/// puts the library beside the application and this finds it.
///
/// Set KHAZANTI_SQLITE to a library path to use another one (the tests do).
void useBundledSqlite() {
  final override = Platform.environment['KHAZANTI_SQLITE'];
  final String? path;
  if (override != null && override.isNotEmpty) {
    path = override;
  } else if (Platform.isAndroid) {
    // Inside the application's package, where the system finds it by its name.
    path = 'libsqlite3mc.so';
  } else {
    final name = Platform.isWindows
        ? 'khazanti_sqlite3.dll'
        : Platform.isMacOS
            ? 'libsqlite3mc.dylib'
            : 'libsqlite3mc.so';
    final beside = File('${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}$name');
    path = beside.existsSync() ? beside.path : null;
  }
  if (path == null) return;
  final library = path;
  for (final os in sqlite_open.OperatingSystem.values) {
    sqlite_open.open.overrideFor(os, () => DynamicLibrary.open(library));
  }
}

/// [sqlite3.open] with the encrypting library in place.
Database openSqlite(String path, {OpenMode mode = OpenMode.readWriteCreate}) {
  useBundledSqlite();
  return sqlite3.open(path, mode: mode);
}
