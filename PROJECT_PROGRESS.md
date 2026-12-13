# Project Progress

## Current state
**Phase 2 (foundation): built, awaiting owner review.** Checked on macOS and an iOS 26.5 simulator. Uncommitted.

### Done
- [x] Workspace: three apps, seven packages; the template was removed
- [x] Domain rules: money, units, invoice totals, permissions, licence policy
- [x] Encrypted databases (desktop and phone), schema v1, verified backup, daily and pre-migration backup
- [x] Accounts, Argon2id passwords, lockout, roles, hash-chained audit log
- [x] Desktop HTTPS server, certificate pinning, pairing with administrator approval
- [x] Desktop screens: first run, sign-in, home, representatives and devices, backup, audit log
- [x] Phone screens: pairing, approval wait, online and offline sign-in, connection check
- [x] Arabic and light by default; English, dark and "same as device" selectable
- [x] Name خزانتي (Khazanti), dark green theme, generated app icons

### Checks (2026-12-13)
`flutter analyze` clean · unit tests: domain 7, data 14, server 8, licence format 3, theme 3, phone 4 · integration: desktop screens on macOS, pairing and sign-in on the iOS simulator against a development server on the same Mac.

### Not done or not verified
- **Windows and Android:** never built or run. Android licences on this Mac are not all accepted.
- **Real devices and Wi-Fi:** not tried. The camera scan, mDNS discovery and the iOS local-network prompt are untested.
- **Licence:** signature verification exists; the applications do not enforce a licence yet (Phase 8).
- **Restore:** implemented and tested in code; no screen (Phase 9).
- **Fonts:** IBM Plex is not bundled; platform fonts are used.
- **Spikes open:** hardware identifiers, mDNS. Arabic PDF works but tables need columns reversed by hand for right-to-left.
- **Licence admin app:** placeholder screen only.
- **Name and trademark:** see [brand guidelines](docs/BRAND_GUIDELINES.md); close existing names and the obvious domains are taken.
- Open business decisions: end of [docs/BUSINESS_RULES.md](docs/BUSINESS_RULES.md).

### Discovery (2026-12-13)
The starting point was an unmodified `flutter create` template with no reusable code.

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
