# Project Progress

## Current state
**Phase 10 (release): started, not complete.** Test builds exist for macOS, Windows and Android; see [Release Guide](docs/RELEASE.md). The phase is done only when signed builds are installed on real hardware.

**Redesign (December 2026):** on `redesign/brand-v2`. See the [report](docs/FINAL_REPORT.md), which also holds the latest test counts.

### Done
- [x] Office staff accounts by role, new passwords, changing one's own password
- [x] New identity and design system; every screen of the three applications rebuilt
- [x] Foundation: encrypted databases, accounts, audit, backup, local HTTPS server, pairing (Phase 2)
- [x] Desktop core: products, warehouses, receiving, ledger, counts, customers, dashboard (Phase 3)
- [x] Distribution: routes, trips, loading with barcode, handover, returns to warehouse (Phase 4)
- [x] Representative app: offline sales, collections, returns, expenses, visits, receipts (Phase 5)
- [x] Signed operations uploaded in order, one acknowledgment each, never stored twice
- [x] Goods sold or returned in the field move in the desktop ledger on receipt; what cannot be recorded is kept as a conflict
- [x] Automatic retry with growing waits; photos sent in chunks that resume and are verified
- [x] Re-sending after a restored backup (new server epoch); suspended and revoked phones
- [x] Load confirmation from the phone; desktop screen of what has arrived
- [x] Approval Center: warnings, approve, reject with reason, clarify, flag, photos, retrying a conflict
- [x] Posting on approval to customer accounts and cash ledgers; return condition decided by the approver
- [x] Exceptions for goods on rejected invoices; reversing a posted invoice
- [x] Cashboxes, custody accounts, receipt and payment vouchers
- [x] End-of-trip settlement with explained differences
- [x] End-of-day count sent from the phone; clarification answered from the phone
- [x] Stock counts by non-approvers wait for approval; reversing receipts and payments
- [x] Trip, related operations and question history on approval cards
- [x] Transfers, set-asides and write-offs by non-approvers wait for approval
- [x] PDF receipts for collections and returns (phone) and vouchers (desktop)
- [x] Device code, signed licence and revocation, checked offline against built-in public keys (Phase 8)
- [x] Desktop enforcement: shut without a running licence, device binding, clock rollback, phone limit
- [x] Seventeen reports with date ranges, sales chart, Excel and PDF export (Phase 9)
- [x] Restore screen (also on a new computer), photos inside backups, fallback when the backup folder is missing
- [x] Notifications bell
- [x] Office invoices: prepared for a trip or sold to any customer, A4 printing, business heading and logo
- [x] Entering data from an Excel workbook, checked first, all or nothing
- [x] Google Play folder and first App Bundle of the representative app
- [x] Demo of the representative app with sample data, without a desktop
- [x] Recovering the owner's sign-in through the product owner
- [x] Full-page invoices, statements in two forms, supplier accounts, six kinds of vouchers, product movement and valuation, simpler navigation and first page (1.4.0)
- [x] Users and permissions: the owner chooses what each office user sees and does (1.5.0)
- [x] The desktop program at phone size, as an Android trial build (1.5.0)
- [x] Office users' phones: pairing, sign-in, and a copy by permission that opens without the network (1.5.0)
- [x] Entering from office users' phones: sales, purchases, returns, money, customers, suppliers and products, offline and sent (1.5.0)
- [x] Approving what phones enter, by choice for each user; conflicts between two people; stock counts, transfers and trips from the phone (1.5.0)
- [x] Sale, sale return, purchase and purchase return on a page as wide as the window; returns at the office (1.5.0)
- [x] The owner's requests of 30 December 2026: quantity correction, short paper on save and print, confirming before closing, first page apart from the figures, market debt and stock available, printed lists of customers and products, parked invoices (1.5.1)
- [x] One account for each customer and supplier, joining duplicates, and the two notes (1.6.0)
- [x] The representative's place with every operation, compulsory, with its map link in the approvals (desktop 1.6.0, representative 1.4.0)
- [x] License Administration app: owner sign-in, customers, signing key, issue, renew, modify, transfer, revoke, backup and restore

### Checks
`flutter analyze` clean · tests: data 155, domain 9, license_format 5, design_system 4, server 15, lost connections 5, representative app 28, licensing end to end 19 (not run again since 1.4.0) · screen tests on macOS: foundation; business day including notifications, reports, a PDF page and a restore through the screens. Phone screens on the iPhone simulator: pairing and a working day; the demo in both languages. Admin app screens on the same simulator.

On 31 December 2026 (1.6.0) the three screen tests ran whole on macOS without a window, at the window's size.

### Not done or not verified
- **1.6.0** was tried on invented data only, without a window on macOS. The upgrade was run on a database made by the released code (108 customers and suppliers, 163 vouchers): every balance, cash box and stock figure was the same after it. It was not run on the owner's data, nor on a Windows 7 PC.
- **The representative's place was never taken by a real phone.** The rules, the refusal while the location is off, the form and the desktop's side are tested; the phone's own answer, its permission page and the map opening from Windows are not. Inside a building a place up to ten minutes old is accepted, with its age shown.
- The whole program on Android has no Google Maps of its own: it hands the address to the phone.
- The owner's requests of 30 December were tried on sample data on macOS only: not on a Windows 7 PC, and not on a real printer. (Closing the window was tried by GitHub's Windows Server 2022.)
- **The whole program on Android:** the five stages of the [plan](docs/ANDROID_PLAN.md) are written. Everything passes in `phone_test.dart` and `phone_link_test.dart`, on macOS at phone size against a real local server. Stages 1 to 3 were also done on the Samsung S23 with invented data; **entering, sending and approving (stages 4 and 5) were never tried on a real phone.** Scanning with the camera, other phones, pairing with a desktop on Windows, and a large office's data are untried. The phone and the desktop must be the same version, 1.5.0.
- The new [invoice and return pages](docs/INVOICE_REQUEST.md) were tried on sample data on macOS, and at phone size there; not on Windows, not on the S23 (its trial build is older), not on the owner's data, and not on a real printer. The refresh key, the price kinds and the bonus of the owner's present program were not clear or were left out.
- Users and permissions were tried on sample data on macOS only. What a user may only look at is held back by the screens, not by the data layer.
- The unreleased desktop work was tried on sample data on macOS only: not on the owner's data, and not on Windows. The representative app is built from this branch through a copy that `apps/representative/tool/assemble.sh` lays out for the newer Flutter; its tests run there.
- **Google Play review:** the demo gives a reviewer a way in; whether Google accepts it is not known until the bundle is submitted.
- Recovering the owner's sign-in needs both applications at 1.2.0. Scanning its QR with a camera and choosing the answer through the file dialog were not tried.
- The Excel template was opened by macOS's own preview, not by Microsoft Excel. The Play bundle has not been uploaded. Desktop 1.2.0 has not been opened on data made by a real 1.0.0 installation; the upgrade is covered by a test.
- PDFs are produced, but saving through the file dialog, the share sheet and real printers were not tried.
- The desktop card for a waiting transfer or write-off is covered by logic tests, not a screen test.
- The new adjustment table was added to database schema 1, as nothing has been released. A development database made earlier must be deleted.
- Desktop photos are stored unencrypted on both sides.
- Download is one full copy each time, not the change feed in the protocol design. Large catalogues are untested.
- Syncing runs only while the phone app is open.
- The restore was tried between two folders with different keys, not on a second physical computer.
- Backups are never deleted automatically; there is no backup on exit.
- PDF report pages are pictures: the text cannot be selected. Saving through the file dialog was not tried.
- The sales chart was not seen with data. Reports were not tried on large volumes; the screen shows the first 300 rows.
- Profit excludes expenses and reversed invoices. Notifications are inside the application only.
- Real devices, Wi-Fi, mDNS, camera and share sheet not tried. **Windows:** built and tested on GitHub's Windows Server 2022, never on an ordinary PC. **Android:** built, never run.
- **A desktop build needs the owner's public key** (`ownerLicenseKeys`) or it cannot be activated ([Licensing §11](docs/LICENSING.md)).
- Admin app: QR scanning with the camera, sharing files, restoring a backup from its screen and Android were not tried. It is Arabic only, without biometrics.
- Licensed modules are not defined yet. Windows hardware readings ran on GitHub's computer only.
- The owner's signing key exists and its public half is in the desktop build. A backup of it is the owner's to keep.
- IBM Plex not bundled.
- Open business decisions: end of [docs/BUSINESS_RULES.md](docs/BUSINESS_RULES.md).

## Plan
Each phase ends with tests, analysis, updated docs, a summary and a request before committing.

| Phase | Work | Done when |
|---|---|---|
| 2 Foundation | workspace and three apps; five spikes; `domain`; database + migrations; auth and roles; design system and l10n; HTTPS server; pairing | a phone pairs with the desktop over pinned TLS; migrations and auth tested; app shells in Arabic and English |
| 3 Desktop core | products, units, warehouses, receiving, ledger, counts, customers, representatives, dashboard | stock and dashboard figures come from the ledger and match tests |
| 4 Distribution | routes, trips, loading with barcode, handover | every handover traceable in the ledger |
| 5 Representative app | offline database, sales, stock, collections, returns, expenses, visits, receipts | a full day works in airplane mode and survives restarts |
| 6 Sync | outbox/inbox, change feed, attachments, retry, restore epoch | the protocol test matrix passes |
| 7 Approval and accounting | Approval Center, posting, exceptions, settlement | end-to-end day balances stock and money |
| 8 Licence admin | app, signing, activation, renewal, revocation; desktop enforcement | activation works fully offline; forged and edited files rejected |
| 9 Reports and operations | reports, PDF/Excel, backup/restore, notifications | restore drill passes on a second machine |
| 10 Release | full testing; Windows, macOS, Android, iOS builds | signed builds installed on real hardware |

**One change from the requested order, proposed:** a minimal backup (manual, verified) is built in Phase 2 together with migrations, because the requirement to back up before every migration cannot wait until Phase 9. Likewise `license_format` verification and a single licence gate are stubbed into the architecture in Phase 2 so features are not retrofitted later.

## Risks
| Risk | Effect | Response |
|---|---|---|
| Arabic PDF layout | badly ordered tables | shaping verified; build a right-to-left table helper |
| No Windows machine | tried only on GitHub's computer; phones, printers and file dialogs untried there | try the installer on an ordinary PC |
| ~13 GB free disk | builds fail | free space |
| Apple Developer account | no iOS devices or notarized Mac build | confirm before Phase 5 |
| Offline revocation is weak | unpaid lifetime customers keep working | prefer time-limited licences |
| Scope | very large product | strict phase gates |
