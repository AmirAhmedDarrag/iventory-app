# Implementation log

Redesign of December 2026. Branch `redesign/brand-v2`, from `ccc6902`.

## What did not change
Posting, approval, settlement, stock, pricing, licence and synchronisation rules; signed message formats; the database schema (still version 1); permissions of each role; application and bundle identifiers. Data made before the redesign opens as it is.

## Changes that touch business data or rules
Listed apart because they matter beyond the screen.

| Change | Effect |
|---|---|
| `Accounts.resetPassword`, `changePassword`, `setActive` | new, owner only except one's own password; each is in the audit log; nobody can suspend themselves |
| Office staff can be created on the desktop | uses `createUser`, which existed without a screen |
| The download to a phone also carries the business name | an added field: older phones ignore it, older desktops simply do not send it |
| End of day needs a cash figure and every count | zero must be written as zero |
| `outOfWholeUnits` | a clearer reason for a sale that was refused before as well |
| Reversing a receipt, or paying, with too little cash | same refusal, its own message (`balance`) |

## By part
**Design system:** tokens, brand drawing, ledger table, fields, panels, states, paper. The class `Brand` became `Palette`, since the database has a `Brand`.

**Desktop:** side navigation in three groups with counts of what waits, `Ctrl/⌘ 1…9` for places and `Ctrl/⌘ Enter` to save; narrow windows show icons only. Every page rebuilt. New: invoice list and detail, searchable pickers, audit search and integrity check, archive and restore of customers, staff and passwords.

**Representative:** Today leads with the next customer; actions fixed at the bottom; sale with running total and what remains; account sheet for appearance, language and sign-out; receipts under the customer's business name.

**License Administration:** same components on its own white tile; licences near their end; problems with a request shown under its field.

**Platform files:** icons on all platforms (adaptive and monochrome on Android), start screens in light and dark, window size and title bar on macOS. Windows runner files edited, **not built**.

## Removed
`notices_button.dart` (notifications moved to the side navigation), two `drawable-v21/launch_background.xml` (one start screen now serves all versions), strings no screen used.

## Faults found by testing the redesign itself
| Fault | Found by |
|---|---|
| A notice with a one-sided border and round corners failed to paint | desktop run |
| The dashboard failed as soon as there were sales to chart | new `screens_test` with real sales |
| Scrolling inside a tab moved to another tab | desktop run |
| The "whole cartons" message also appeared when stock was simply short | unit test |
| Dates reversed in the administrator's list, dark icon on a dark button | looking at screenshots |
| A back arrow on the pairing page while its dialog was open | using the app by hand |
| "My stock" did not fit with text at 150 %; "synced" stayed in the old language; a customer in credit shown as owing −50.00 | the phone run in English and with large text |
