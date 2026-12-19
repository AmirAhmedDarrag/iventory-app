// Prints how far loading the encrypting SQLite library gets (used by CI).
import 'dart:io';

import 'package:khazanti_data/khazanti_data.dart';
import 'package:sqlite3/sqlite3.dart';

void say(String text) {
  stdout.writeln(text);
  stdout.flush();
}

void main() {
  say('library: ${Platform.environment['KHAZANTI_SQLITE']}');
  useBundledSqlite();
  say('override set');
  final db = sqlite3.openInMemory();
  say('opened, version ${sqlite3.version}');
  db.execute("PRAGMA cipher = 'chacha20'");
  say('cipher set');
  db.execute("PRAGMA key = 'secret'");
  say('key set');
  db.execute('CREATE TABLE t (a INTEGER)');
  db.execute('INSERT INTO t VALUES (1)');
  say('rows: ${db.select('SELECT count(*) AS n FROM t').first['n']}');
  db.dispose();
  final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}probe.db');
  if (file.existsSync()) file.deleteSync();
  final disk = sqlite3.open(file.path);
  say('file opened');
  disk.execute("PRAGMA key = 'secret'");
  disk.execute('CREATE TABLE t (a INTEGER)');
  say('file written');
  disk.dispose();
  say('done');
}
