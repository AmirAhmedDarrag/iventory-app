# Windows 7 branch

The `windows7` branch builds the desktop for Windows 7 SP1 and later (64-bit).
It is a separate line of the code because Flutter 3.19, the last release that
runs on Windows 7 and 8, cannot build what `main` uses.

What differs from `main`:

- Flutter 3.19.5 and Dart 3.3 (`main` uses Flutter 3.47). No pub workspace: every
  package has its own `pubspec.lock`. The licence tool is not
  built here; it stays on `main`. The representative app is built from a copy that
  `apps/representative/tool/assemble.sh` lays out for the newer Flutter.
- Older packages (Riverpod 2, drift 2.19, sqlite3 2.x). The generated drift files
  are rebuilt for them with `dart run build_runner build` in `packages/data`.
- The databases keep the same encryption (SQLite3 Multiple Ciphers, ChaCha20), so
  a backup or a database moves between this build and `main`. Flutter 3.19 cannot
  compile the library, so CI builds it as `khazanti_sqlite3.dll` beside the program;
  `useBundledSqlite()` in `packages/data` loads it (`KHAZANTI_SQLITE` overrides the path).
- No Bonjour advertising on Windows (Windows 7 has none). Phones pair with the
  code and the address, as they do anywhere else. The Bonjour plugin is still
  built, and its calls exist only on Windows 10, so `windows/CMakeLists.txt` binds
  `dnsapi.dll` on first use (`/DELAYLOAD`). Bound at start, Windows 7 would refuse
  to open the program.
- Clipboard copy for WhatsApp uses Windows PowerShell 2 compatible commands.
- The Windows manifest lists Windows 7 and 8, the installer is made with Inno
  Setup 6.2.2 (`MinVersion=6.1sp1`).

## Nothing to install first

The build asks only for what a Windows 7 with Service Pack 1 has by itself. No
update or runtime package is installed on the computer before the program:

- The C and C++ runtime is inside `Khazanti.exe` and each plugin (`/MT`, set in
  `windows/CMakeLists.txt`), so the Universal C Runtime update (KB2999226) and the
  Visual C++ package are not needed. No `msvcp140` or `vcruntime140` files ship.
- `d3dcompiler_47.dll`, which Flutter draws with and Windows 7 gets only from
  KB4019990, ships beside the program. It is Microsoft's copy from the Windows SDK.
- Service Pack 1 itself is still needed, and a 64-bit Windows.

GitHub makes two files from the same build, both kept in a draft release:

- `khazanti-desktop-<version>-windows-setup.exe`, the installer. It needs an
  administrator and opens the firewall for the phones.
- `khazanti-desktop-<version>-windows-portable.zip`: unpack the `Khazanti` folder
  anywhere, a USB stick included, and open `Khazanti.exe`. Nothing is installed.
  The data is still kept in `%APPDATA%\Khazanti\Khazanti`, and Windows asks once
  about the firewall when the phones' server starts; allow private networks.

The "Windows 7 check" step of `.github/workflows/windows.yml` reads what every
shipped file asks of Windows when it opens. It fails on a runtime that would have
to be installed, on a library Windows 7 does not have, and on a call that came with
Windows 8 or 10. It is a check, not a test: nothing here has been run on a real
Windows 7, and it cannot see what a file looks for only while running.

Tests on a Mac need the library too:
`KHAZANTI_SQLITE=/path/to/libsqlite3mc.dylib dart test` in `packages/data`.
