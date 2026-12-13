# Project Progress

## Current state
**Phase 5 (representative app): built.** Checked on macOS and the iOS simulator only.

### Done
- [x] Foundation: encrypted databases, accounts, audit, backup, local HTTPS server, pairing (Phase 2)
- [x] Desktop core: products, warehouses, receiving, ledger, counts, customers, dashboard (Phase 3)
- [x] Distribution: routes, trips, loading with barcode, handover, returns to warehouse (Phase 4)
- [x] Phone downloads its products, prices, customers, trip and stock after signing in
- [x] Offline on the phone: cash, credit and part-paid invoices, collections, customer returns, expenses, visits, new-customer requests, photos
- [x] Selling rules on the phone: prices, discount limit, minimum price, credit limit, no overselling, expired batches not sold
- [x] Day figures and monthly targets, stock and its history, PDF receipt with sharing
- [x] Every record saved at once with a signed outbox entry

### Checks
`flutter analyze` clean · unit tests: domain 8, data 33, server 8, licence format 3, theme 2, phone 4 · screen tests: desktop on macOS (foundation, business day), phone on the iOS 26.5 simulator against a development desktop (pair, download, a full day, PDF file).

### Not done or not verified
- **Nothing is uploaded yet** (Phase 6). Records stay on the phone, marked as waiting. The desktop does not know about them.
- Confirming a load on the phone (Phase 6), settlement (Phase 7).
- No GPS or map. Past invoices are limited to those made on this phone; the desktop history shows account entries only.
- Photos are stored as ordinary files in the app's private folder, not encrypted like the database.
- Camera, barcode scanning, photo picking and the share sheet have not been tried by hand or on a real device. Airplane mode was not tried on a device.
- **Windows and Android:** never built or run.
- **Licence:** not enforced yet (Phase 8). **Restore:** no screen (Phase 9). IBM Plex not bundled.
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
| No Windows machine | Windows untested | provide a PC or CI before Phase 3 ends |
| ~13 GB free disk | builds fail | free space |
| Apple Developer account | no iOS devices or notarized Mac build | confirm before Phase 5 |
| Offline revocation is weak | unpaid lifetime customers keep working | prefer time-limited licences |
| Scope | very large product | strict phase gates |
