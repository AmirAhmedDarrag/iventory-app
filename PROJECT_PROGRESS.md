# Project Progress

## Current state
**Phase 1 (discovery and planning): written, awaiting owner review.** No application code.

### Discovery (2026-12-13)
- Git branch `main`, no commits; every file untracked.
- Contents: unmodified `flutter create` template named `inventory` (`com.example.inventory`, all six platforms). No reusable code, assets or documentation.
- Toolchain gaps: see [docs/INSTALLATION_GUIDE.md](docs/INSTALLATION_GUIDE.md).

### Phase 1 deliverables
- [x] Architecture, database schemas and relationships, sync protocol, API draft
- [x] Licensing, security, business rules, backup, testing strategy
- [x] Schema integrity script passes
- [ ] Product name chosen by owner
- [ ] Logo and icons (after the name), brand guideline completed
- [ ] Open decisions confirmed ([docs/BUSINESS_RULES.md](docs/BUSINESS_RULES.md), end)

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
| Arabic PDF rendering | unreadable invoices | spike first in Phase 2 |
| No Windows machine | Windows untested | provide a PC or CI before Phase 3 ends |
| ~16 GB free disk | builds fail | free space |
| Apple Developer account | no iOS devices or notarized Mac build | confirm before Phase 5 |
| Offline revocation is weak | unpaid lifetime customers keep working | prefer time-limited licences |
| Scope | very large product | strict phase gates |
