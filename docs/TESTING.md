# Testing

**Status: strategy (Phase 1).** The only test that exists today checks the design schemas:

```bash
python3 -B docs/schema/check.py
```
`test/widget_test.dart` is the untouched Flutter template test.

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
