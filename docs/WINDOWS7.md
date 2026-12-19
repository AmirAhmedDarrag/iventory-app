# Windows 7 branch

The `windows7` branch builds the desktop for Windows 7 SP1 and later (64-bit).
It is a separate line of the code because Flutter 3.19, the last release that
runs on Windows 7 and 8, cannot build what `main` uses.

What differs from `main`:

- Flutter 3.19.5 and Dart 3.3 (`main` uses Flutter 3.47). No pub workspace: every
  package has its own `pubspec.lock`. The phone app and the licence tool are not
  built here; they stay on `main`.
- Older packages (Riverpod 2, drift 2.19, sqlite3 2.x). The generated drift files
  are rebuilt for them with `dart run build_runner build` in `packages/data`.
- The databases keep the same encryption (SQLite3 Multiple Ciphers, ChaCha20), so
  a backup or a database moves between this build and `main`. Flutter 3.19 cannot
  compile the library, so CI builds it as `khazanti_sqlite3.dll` beside the program;
  `useBundledSqlite()` in `packages/data` loads it (`KHAZANTI_SQLITE` overrides the path).
- No Bonjour advertising on Windows (Windows 7 has none). Phones pair with the
  code and the address, as they do anywhere else.
- Clipboard copy for WhatsApp uses Windows PowerShell 2 compatible commands.
- The Windows manifest lists Windows 7 and 8, the installer is made with Inno
  Setup 6.2.2 (`MinVersion=6.1sp1`).

The "Windows 7 check" step of `.github/workflows/windows.yml` lists every file's
imports and warns about calls that only Windows 8 or 10 has. It is a check, not a
test: nothing here has been run on a real Windows 7.

Windows 7 itself needs Service Pack 1 and the Universal C Runtime update
(KB2999226) to run programs built with a current C++ compiler.

Tests on a Mac need the library too:
`KHAZANTI_SQLITE=/path/to/libsqlite3mc.dylib dart test` in `packages/data`.
