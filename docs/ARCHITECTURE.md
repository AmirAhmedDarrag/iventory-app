# Architecture

**Status: the foundation is implemented (Phase 2); business features below are still design.**

## 1. System
```mermaid
flowchart LR
  subgraph Warehouse LAN - no internet
    D[Desktop app<br/>Windows / macOS<br/>UI + domain + SQLite + HTTPS server]
    M[Representative app<br/>Android / iOS<br/>SQLite + outbox]
    M <-->|pinned TLS, mDNS / QR| D
  end
  L[License Admin app<br/>owner's phone] -. signed file / QR .-> D
  D -. activation request .-> L
```
The License Admin app never talks to the desktop over a network.

## 2. Repository layout
One repository, Dart pub workspace:
```
apps/
  desktop/          Windows, macOS
  representative/   Android, iOS
  license_admin/    Android, iOS
packages/
  domain/           pure Dart: money, units, pricing, invoice, stock and settlement rules
  protocol/         messages, signing, pinned API client
  data/             SQLite schemas, repositories, passwords, audit, backup
  server/           local HTTPS server and certificate
  license_format/   licence parsing and verification (no signing)
  design_system/    tokens, theme, components, fonts
  l10n/             Arabic and English strings, formatting
docs/  brand/
```
`domain`, `protocol` and `license_format` have no Flutter dependency, so they are tested quickly and shared by the device (preview) and the server (authority).

## 3. Layers inside each app
Today: screens in the app, state in one controller or provider set, data and rules in the packages. Feature folders with `presentation` → `application` → `data` arrive with the Phase 3 features. UI never writes tables directly.

## 4. Technology choices
Versions seen on pub.dev on 2026-12-13; they are pinned when added.

| Concern | Choice | Why / trade-off |
|---|---|---|
| Database | `drift` 2.36 on `sqlite3` 3.9 with SQLite3 Multiple Ciphers | typed SQL, migrations, transactions; `sqlcipher_flutter_libs` is end-of-life |
| State and DI | `flutter_riverpod` 3.5 | one mechanism for both |
| Navigation | Flutter `Navigator` | a router is not needed yet |
| Server | `shelf` + `shelf_router` | pure Dart, runs in the app's main isolate; database work runs on a background isolate |
| Crypto | `cryptography` 2.9 (Ed25519, AES-GCM, Argon2id) | pure-Dart Argon2id may be slow; benchmark, else native |
| Secure storage | `flutter_secure_storage` 11 | |
| Discovery | `bonsoir` 7 | mDNS can be blocked by routers; QR and manual IP cover it |
| Barcode | `mobile_scanner` 7 | desktop uses USB keyboard-wedge scanners |
| PDF / print | `pdf` + `printing` | **Arabic shaping and mixed-direction text are a risk** |
| Excel | to be chosen | `excel` has had no release since 2024-08; evaluate alternatives and licences |
| TLS certificate | `basic_utils`, EC P-256 | the key is stored in the encrypted database |

## 5. Spikes
| Question | Result |
|---|---|
| Arabic PDF with mixed Latin text | shaping correct; tables do not mirror column order, so it must be done by hand; narrow columns wrap badly |
| Certificate generation and pinning | works (macOS, iOS simulator); Android untested |
| Encrypted database via build hooks | works on macOS and iOS simulator; Windows and Android untested |
| Hardware identifiers | not done |
| mDNS on a real iPhone and Wi-Fi | not done |

## 6. Decisions and trade-offs
| Decision | Alternative | Reason |
|---|---|---|
| SQLite, one writer | PostgreSQL | no server to install at a customer; one desktop writes |
| Server inside the desktop app | background service | required: stops when the app closes; consequence: phones can only sync while it is open |
| Append-only ledgers with balance projections | editable balances | auditability; projections are rebuildable |
| Stock as double-entry between accounts | per-table stock counters | custody, quarantine and damage are just accounts |
| Operations, not record replication | two-way table merge | no silent overwrites |
| Modules in one repo | three repositories | shared rules must not drift apart |

## 7. Platform constraints
- Windows builds need a Windows machine or a Windows CI runner; they cannot be produced on macOS.
- iOS has no reliable background sync; sync runs while the app is in the foreground. Android may add a WorkManager retry.
- iOS distribution (representative and licence apps) needs an Apple Developer Program membership.
- macOS release needs Developer ID signing and notarization. The App Sandbox is off so backups can go to any folder or USB drive; this rules out the Mac App Store.
- Multiple desktops writing at once is not supported.
