# Testing

**Status: foundation tests exist (Phase 2).**

```bash
for p in domain data server license_format; do (cd packages/$p && dart test); done
cd apps/license_admin && flutter test
```
```bash
(cd packages/design_system && flutter test) && (cd apps/representative && flutter test)
```
Desktop screens on macOS, with temporary data:
```bash
cd apps/desktop && flutter test integration_test/foundation_test.dart -d macos
```
```bash
cd apps/desktop && flutter test integration_test/business_test.dart -d macos
```
On Windows, `.github/workflows/windows.yml` runs the tests of the packages and the desktop, the three screen runs, and an install, open and uninstall of the installer.

Phone against a desktop, on a simulator on the same Mac: run `dart run tool/dev_server.dart` in `packages/server` (it holds a small trip to sell from), then pass the printed code:
```bash
cd apps/representative && flutter test integration_test/pairing_test.dart -d <simulator-id> --dart-define=CODE=<code>
```
The demo needs no server:
```bash
cd apps/representative && flutter test integration_test/demo_test.dart -d <simulator-id>
```
The pictures of the Google Play listing come from the same server started with `store ar` or `store en`, and `integration_test/store_shots_test.dart` with `--dart-define=LANGUAGE=ar` or `en`; then `python3 store/google-play/graphics/build.py`.

The integration run removes the app from the simulator when it ends.

## Levels
| Level | Covers | Runs |
|---|---|---|
| Unit | `domain`, `protocol`, `license_format`: stock equations, unit conversion, pricing, discounts, totals and rounding, settlement, permissions, licence validation, expiry, binding | every change |
| Integration | DAOs, migrations, API auth, pairing, sync both ways, approval and posting, backup/restore, licence import | every change |
| Widget / golden | key screens in Arabic (RTL) and English (LTR), generated documents | every change to UI |
| End-to-end | a full business day | per phase and release |

Property-based tests check ledger invariants over random operation sequences: goods are conserved, balances equal the rebuild, no document posts twice.

## End-to-end business day
Create trip → assign representative → load stock → download to phone → disconnect → invoices, collections, returns, expenses, visits → reconnect → sync → approve some, reject some → resolve exceptions → settle → verify stock, money and audit history. Variants: several representatives at once, cut connections, repeated uploads, app restarts, restore mid-day.

## Release gates
`dart analyze` clean · all tests pass · manual run on a real Windows PC, Mac, Android phone and iPhone · real 80 mm and A4 printing in Arabic · security tests in [SECURITY.md](SECURITY.md).
