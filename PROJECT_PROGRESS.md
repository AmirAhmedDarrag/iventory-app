# Project Progress

## Current state
**Phase 3 (desktop core): built, awaiting owner review.** Checked on macOS only. Phase 2 is committed (03064c3).

### Done in Phase 3
- [x] Products: units with factors, barcodes, selling and minimum prices with history, categories, brands, tax, minimum stock, archive, movement history
- [x] Warehouses, suppliers, receiving, transfers, damaged/expired/quarantine, write-off, stock counts; every change is a ledger movement
- [x] Batches and expiry dates, first-expiry-first-out on transfers
- [x] Moving weighted average cost per warehouse, derived from the ledger
- [x] Customers with address, representative, credit limit, opening balance and statement
- [x] Representative selling terms and targets
- [x] Dashboard from stored records

### Checks
`flutter analyze` clean · unit tests: domain 8, data 22, server 8, licence format 3, theme 2, phone 4 · desktop screen tests on macOS: foundation and a first business day (warehouse, product, receipt, count, customer, dashboard). The phone app was not changed in this phase.

### Not done or not verified
- **Left out of Phase 3:** product images, storage locations inside a warehouse, stock reservations (nothing creates them yet), customer location and notes, customer-specific prices and quantity pricing (needed by selling, Phase 5), supplier returns, editing or archiving warehouses, suppliers, units, categories and brands.
- Sales, collections, approvals and trips show as zero on the dashboard until their phases record them.
- Stock adjustments post immediately for users with the inventory permission; there is no second-person approval.
- **Windows and Android:** never built or run. Real devices and Wi-Fi not tried.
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
