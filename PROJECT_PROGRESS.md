# Project Progress

## Current state
**Phase 4 (distribution): built, awaiting owner review.** Checked on macOS only.

### Done
- [x] Foundation: encrypted databases, accounts, audit, backup, local HTTPS server, pairing (Phase 2)
- [x] Desktop core: products, warehouses, receiving, ledger, counts, customers, dashboard (Phase 3)
- [x] Routes with visit order; trips with their own copy of the customers
- [x] Load orders that reserve stock, barcode scanning, partial loading with a reason
- [x] Handover to the representative as ledger movements, with a confirmation record
- [x] Return of unsold goods, trip closing and cancelling

### Checks
`flutter analyze` clean · unit tests: domain 8, data 28, server 8, licence format 3, theme 2, phone 4 · desktop screen tests on macOS: foundation, and a business day including a full trip.

### Not done or not verified
- Confirmation on the representative's phone arrives with sync (Phase 6); for now it is a paper signature or a manager override.
- A trip can be closed without settling money or differences; goods not taken back stay on the representative. Settlement is Phase 7.
- Scanning was tested by typing codes, not with a physical scanner.
- Product images, storage locations, customer-specific prices, supplier returns, editing warehouses and suppliers: not built.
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
