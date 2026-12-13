# Architecture

**Status: design (Phase 1). The repository still contains only the default Flutter template.**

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

## 2. Repository layout (Phase 2)
One repository, Dart pub workspace:
```
apps/
  desktop/          Windows, macOS
  representative/   Android, iOS
  license_admin/    Android, iOS
packages/
  domain/           pure Dart: money, units, pricing, invoice, stock and settlement rules
  protocol/         DTOs, operation envelope, API contract
  license_format/   licence parsing and verification (no signing)
  design_system/    tokens, theme, components, fonts
  l10n/             Arabic and English strings, formatting
docs/  brand/
```
`domain`, `protocol` and `license_format` have no Flutter dependency, so they are tested quickly and shared by the device (preview) and the server (authority).

The current template at the root (including `web/` and `linux/`, which are out of scope) will be replaced by this layout in Phase 2. It holds no custom code.

## 3. Layers inside each app
Feature folders (`sales/`, `inventory/`, …), each with `presentation` → `application` (use cases, permissions, transactions) → `data` (repositories over DAOs). Domain rules come from `packages/domain`. UI never writes tables directly. Repository interfaces keep SQLite details inside `data`, which is what a later PostgreSQL move would replace.

## 4. Technology choices
Versions seen on pub.dev on 2026-12-13; they are pinned when added.

| Concern | Choice | Why / trade-off |
|---|---|---|
| Database | `drift` 2.36 on `sqlite3` 3.9 with SQLite3 Multiple Ciphers | typed SQL, migrations, transactions; `sqlcipher_flutter_libs` is end-of-life |
| State and DI | `flutter_riverpod` 3.5 | one mechanism for both |
| Navigation | `go_router` 18 | |
| Server | `shelf` + `shelf_router` | pure Dart, runs in the app, in a separate isolate |
| Crypto | `cryptography` 2.9 (Ed25519, AES-GCM, Argon2id) | pure-Dart Argon2id may be slow; benchmark, else native |
| Secure storage | `flutter_secure_storage` 11 | |
| Discovery | `bonsoir` 7 | mDNS can be blocked by routers; QR and manual IP cover it |
| Barcode | `mobile_scanner` 7 | desktop uses USB keyboard-wedge scanners |
| PDF / print | `pdf` + `printing` | **Arabic shaping and mixed-direction text are a risk** |
| Excel | to be chosen | `excel` has had no release since 2024-08; evaluate alternatives and licences |
| TLS certificate generation | to be chosen | `basic_utils` is a candidate |

## 5. Spikes before building on an assumption (early Phase 2)
1. Arabic invoice PDF with mixed Latin SKUs and numbers, on 80 mm and A4.
2. Self-signed certificate generation and pinning, Android and iOS.
3. Encrypted database via build hooks on all four platforms in use.
4. Hardware identifiers readable on Windows and in a notarized macOS app.
5. mDNS on iOS (local-network permission, Bonjour declaration).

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
- macOS release needs Developer ID signing and notarization.
- Multiple desktops writing at once is not supported.
