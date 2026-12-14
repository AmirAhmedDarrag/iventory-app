# Release Guide

**Status (Phase 10, 2026-12-14): test builds only. Nothing here is ready to give to a customer.**

| Build | State |
|---|---|
| macOS desktop (Intel and Apple silicon) | built in release mode; starts; signed ad hoc only, not notarized |
| Android representative and admin (arm64) | built in release mode; signed with the **debug** key; not installed on a device |
| iOS representative and admin | compile in release mode without signing; no installable file |
| Windows desktop | **not built**: needs a Windows PC or CI runner |

## Before the first real release
1. **Licence key.** In the admin app create the signing key, back it up, and copy the `LICENSE_KEYS=...` line it shows. A desktop built without it cannot be activated.
2. **Android signing.** Create one keystore per application, keep it and its passwords backed up outside the repository (losing it means updates cannot be installed over the old application), and add `apps/<app>/android/key.properties`:
   ```
   storeFile=/absolute/path/to/release.jks
   storePassword=...
   keyAlias=...
   keyPassword=...
   ```
3. **Apple.** An Apple Developer Program membership, for installing on iPhones and for signing and notarizing the Mac application. Without notarization macOS warns or refuses to open a downloaded copy.
4. **Windows.** A Windows PC with Flutter and Visual Studio (desktop C++). A code-signing certificate avoids the SmartScreen warning.
5. Raise `version:` in each `apps/*/pubspec.yaml`.

## Build commands
From the application's folder. Desktop (on the matching computer):
```bash
flutter build macos --release --dart-define=LICENSE_KEYS=<keyId>:<key>
flutter build windows --release --dart-define=LICENSE_KEYS=<keyId>:<key>
```
Phones:
```bash
flutter build apk --release
flutter build ipa --release
```
The admin application is for the owner only and is never given to customers.

## Release gates
[TESTING.md](TESTING.md). Still open: a run on a real Windows PC, Android phone and iPhone; restore on a second computer; Arabic printing on real 80 mm and A4 printers.
