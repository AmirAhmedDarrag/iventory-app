# Installation Guide

**Status: test builds only** ([Release Guide](RELEASE.md)). Customer installation steps will be written when signed builds exist. This page records the development environment as checked on 2026-12-14.

| Item | State | Needed for |
|---|---|---|
| Flutter 3.47.9 / Dart 3.13.7 | installed | everything |
| Xcode 27.2, CocoaPods 1.17.0 | installed; iOS 27.2 simulator runtime not installed (an iOS 26.5 simulator is available) | macOS, iOS |
| Android SDK 36.1.0 | installed; `flutter doctor` reports some licences not accepted, arm64 release builds succeed | Android |
| Free disk space | about 13 GB | release builds nearly filled it; run `flutter clean` between platforms |
| Windows machine or CI runner | not available here | Windows builds and testing |
| Apple Developer Program | unknown | iOS devices, macOS notarization |

A desktop release must be built with the owner's public key ([Licensing](LICENSING.md) §11). After installing, open «الترخيص», create the activation request, send it to the owner and import the file they return.

To accept the Android licences:
```bash
flutter doctor --android-licenses
```
