# Changelog

## Unreleased
### Added
- Activation by device code: the desktop opens on an activation page and needs a licence file or code for this computer. Without a running licence it stays shut, with no grace period; data is kept. Licences issued earlier are not accepted.
- Android 1.0.0 of the representative and License Administration applications, signed with release keys. Their records are excluded from Android's cloud backup and phone-to-phone transfer.
- New identity and design system; every screen of the three applications rebuilt ([report](docs/FINAL_REPORT.md)).
- Office staff accounts, password resets and changing one's own password; invoice list and detail; audit search; licences near their end.
- Phase 10 (partial): tests for malformed and oversized requests and damaged backups and databases, Android release signing from a key kept outside the repository, and a release guide.
- Phase 9: sixteen reports with Excel and PDF export, a sales chart, the restore screen, photos inside backups, a fallback when the backup folder is missing, and notifications.
- Phase 8 licensing: activation request, Ed25519-signed licences and revocations, offline enforcement on the desktop (device binding, expiry with grace, clock rollback, phone limit) and the License Administration app.
- Approval of transfers, set-asides and write-offs; PDF collection and return receipts and receipt and payment vouchers.
- End-of-day count and clarification replies from the phone; approval of stock counts; reversing receipts and payments.
- Phase 7 approval and accounting: Approval Center, posting, exceptions, cash accounts and vouchers, invoice reversal, settlement.
- Phase 6 synchronisation: signed uploads, conflicts, retry, resumable photos, re-send after restore, load confirmation, incoming screen.
- Phase 5 representative app: data download, offline sales, collections, returns, expenses, visits, receipts, signed outbox.
- Phase 4 distribution: routes, trips, load orders with barcode scanning, handover, return to warehouse.
- Phase 3 desktop core: products and units, warehouses, receiving, transfers, adjustments, stock counts, customers, representative terms, dashboard.
- Phase 2 foundation: Dart workspace with three applications and seven packages.
- Encrypted SQLite databases, migrations framework, verified backups.
- Accounts, roles, audit log, local HTTPS server with pinned certificate, device pairing.
- Arabic and English interface; light (default), dark and device modes.
- Phase 1 design documents and design database schemas with an integrity check script.
- Brand guideline for Khazanti · خزانتي with logo mark and lockups.

### Changed
- Replaced the default Flutter README and removed the Flutter template.
- The product is named Khazanti · خزانتي (was Makhzora); dark green is the main colour.
