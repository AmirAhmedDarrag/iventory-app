# Changelog

## Unreleased
### Added
- **1.3.1 of the desktop and the representative app.**
- Selling on account is always allowed: the customer's credit limit and the representative's "may sell on credit" switch are gone. A new sale starts as all on account, and the representative's sale starts with nothing paid.
- Payment by e-wallet (Vodafone, Etisalat or Orange Cash) and InstaPay, beside cash and bank transfer, with its reference. They go into the bank box.
- Supplier receipts can be taken back from "Supplier receipts" on the warehouses page, while the goods are still there. Cancelling an invoice a representative made now also takes back what the customer paid on it.
- **1.3.0 of the desktop and the representative app.**
- Every invoice and receipt carries the customer's account statement: previous balance, this paper, what was paid, and the total due now.
- The representative's papers (sale and collection receipts, returns, and the office's invoice before delivery) use the same layout as the office's: boxed details, dark table head, boxed totals and the logo as a faint watermark. A collection opens its receipt as soon as it is saved, and the invoice can be shared as a PDF.
- On the desktop an invoice is seen first in a preview, with WhatsApp, save as PDF and print buttons; nothing is saved or sent until one is pressed.
- Warehouses, suppliers, units, categories, brands, expenses, expense categories and staff names can be edited.
- **1.2.0 of the three applications.**
- The Windows desktop and its installer, built and tested by GitHub. One copy opens at a time, the window fits small screens, and the installer lets phones through the firewall on private networks.
- "Forgot your username or password?" on the desktop's sign-in page: the owner sends a recovery code, the product owner signs an answer in License Administration, and the owner sees the username and chooses a new password. Works offline, once, on that computer only.
- A demo of the representative app with sample data, opened from its first screen without a desktop. It runs in memory, sends nothing, and is erased on leaving.
- **1.1.0 of the desktop and the representative app.** The desktop database moves to version 2 by itself, after copying the old one.
- Invoices prepared at the office for a trip, printed on A4, and delivered from the phone under their printed number.
- Invoices sold from the office to any customer, posted at once, with printing and reversal.
- The business name, a line and a logo, entered at first run, on invoices, receipts and vouchers.
- Entering every kind of record from one Excel workbook, with an example to download, a check that lists problems by row, and all-or-nothing entry.
- The Google Play folder of the representative app (`store/google-play`): bundle, icon, pictures, texts in Arabic and English, privacy policy and answers for the console.
- The user guide grew to 41 pages: installing on Windows and Mac with pictures from Windows 10 and 11 style screens, making the network private, updating and moving to a new computer, stock states, phones, trips, exceptions and the messages a representative may see.
- Arabic user guide (`docs/user-guide`) and a silent promo video (`brand/promo`), both built from screenshots with sample data.
- The owner's public licence key is built into the desktop.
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
