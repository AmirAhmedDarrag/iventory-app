# Release Guide

**Status (Phase 10, 2026-12-14): the Android applications are signed for release but have not been tried on a device. The desktop builds are for testing only.**

| Build | State |
|---|---|
| Windows desktop 1.6.0 (code 14), for Windows 7 and later | built by GitHub from `windows7`; see [WINDOWS7.md](WINDOWS7.md); not code-signed |
| Android whole program 1.6.0 (code 14), `dist/khazanti-office-1.6.0.apk` | built 2026-12-31 with Flutter 3.19.5, signed with a debug key: installs over 1.5.0, cannot be published; not tried on a phone |
| Android representative 1.4.0 (code 8), `dist/khazanti-rep-1.4.0.apk` and the Google Play bundle `store/google-play/khazanti-rep-1.4.0-8.aab` | built 2026-12-31 through `apps/representative/tool/assemble.sh`, signed with the representative key; the location was not tried on a phone |
| macOS desktop 1.3.1 (code 6) (Intel and Apple silicon), `dist/khazanti-desktop-1.3.1-macos.dmg`; built 2026-12-18, signed ad hoc only, not notarized; 1.2.0 below was the earlier build |
| macOS desktop 1.2.0 (Intel and Apple silicon) | built in release mode with the owner's public key; 1.0.0 was seen to start, 1.2.0 was not started outside the tests; not yet activated with a licence from the owner's phone; signed ad hoc only, not notarized |
| Android representative 1.3.0 (code 5), `dist/khazanti-rep-1.3.0.apk` and the Google Play bundle `store/google-play/khazanti-rep-1.3.0-5.aab`; built 2026-12-18, signed with the representative key (certificate `05f10cd3…8d93209f`), not yet opened on a device |
| Android representative 1.2.0 and admin 1.2.0 (32 and 64-bit) | built in release mode and signed with their own release keys; not yet opened on a device |
| Google Play bundle of the representative 1.2.0 (code 4) | built and signed with the representative key; target API 36, native code aligned for 16 KB pages; not uploaded. Everything for the listing is in [`store/google-play`](../store/google-play/README.txt) |
| iOS representative and admin | compile in release mode without signing; no installable file |
| Windows desktop 1.2.0 | installer built by GitHub (`.github/workflows/windows.yml`), not code-signed; installed, opened and uninstalled there on Windows Server 2022; not tried on a customer's PC |

## Before the first real release
1. **Licence key: done on 2026-12-14**, the owner's public key is in the code. For a new key: In the admin app create the signing key, back it up, and put the value of the `LICENSE_KEYS=...` line it shows in `ownerLicenseKeys` (`apps/desktop/lib/src/fingerprint.dart`). A desktop built without it cannot be activated.
2. **Android signing: done on 2026-12-14.** The keys are outside the repository; back them up. Certificates (SHA-256, public): representative `05f10cd3…8d93209f`, admin `7d5f3ebd…13a24e1`. On a new computer, copy the backed-up keys there (never create new ones: losing them means updates cannot be installed over the old application) and add `apps/<app>/android/key.properties`:
   ```
   storeFile=/absolute/path/to/release.jks
   storePassword=...
   keyAlias=...
   keyPassword=...
   ```
3. **Apple.** An Apple Developer Program membership, for installing on iPhones and for signing and notarizing the Mac application. Without notarization macOS warns or refuses to open a downloaded copy.
4. **Windows.** A code-signing certificate avoids the SmartScreen warning.
5. Raise `version:` in each `apps/*/pubspec.yaml`.

## Build commands
From the application's folder. Desktop (on the matching computer):
```bash
flutter build macos --release
flutter build windows --release
```
Without a Windows PC, GitHub tests and builds it; the installer is in the run's `khazanti-windows-setup` file for seven days, and goes in `dist/`:
```bash
gh workflow run windows.yml --ref <branch>
```
`workflow run` works once the file is on `main`; until then a push that changes `apps/desktop/windows` starts it.
Phones:
```bash
flutter build apk --release --target-platform android-arm,android-arm64
flutter build appbundle --release   # representative, for Google Play
flutter build ipa --release
```
On the `windows7` branch the representative app is built from a copy: `apps/representative/tool/assemble.sh <empty folder>`, with the newer Flutter first in `PATH`.
The admin application is for the owner only and is never given to customers.

## Release gates
[TESTING.md](TESTING.md). Still open: a run on an ordinary Windows PC, a real Android phone and iPhone; restore on a second computer; Arabic printing on real 80 mm and A4 printers.
