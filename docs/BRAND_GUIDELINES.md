# Brand Guidelines

**Status: draft (Phase 1). The name is not confirmed, and no trademark clearance has been done.**

## 1. Name

### Recommendation: Ohda · عُهدة
*ʿOhda* is what a person is entrusted with and answerable for: a representative's goods and cash are literally their *ʿohda*. That is the product's central idea (custody is tracked separately from accounting). Short, pronounceable in English, already natural in Egyptian business speech.

### What a quick check on 2026-12-13 found
| Check | Result |
|---|---|
| Apple App Store (EG, SA, US), Arabic "عهدة" | an app titled **عهدة** (seller: Abdulrahman Bin rashed) and another titled **uhda**, both Business category |
| App Store, Latin "ohda" | nothing relevant |
| Web search | no inventory or distribution product or company of that name surfaced |
| ohda.com, ohda.app, ohda.io, getohda.com | registered |
| ohdaapp.com, ohdasoft.com, ohdaerp.com, ohdahub.com | no registration record or DNS found (confirm at a registrar) |
| Trademark registries | **not searched** |

Weaknesses: عُهدة is an ordinary accounting word, so it is likely hard to protect alone as a mark, and another publisher's app already uses it as its title. A stylised logo plus a descriptor ("Ohda Distribution / عُهدة للتوزيع") reduces the problem but does not remove it. Before spending on the name, have a trademark agent search Egypt (and any export market) in classes 9 and 42.

### Alternatives considered
| Name | Meaning | Issue found |
|---|---|---|
| Hamoula · حمولة | a load | حمولة apps already exist (logistics platform); .com and .app registered |
| Jard · جرد | stock count | app named Jard exists; describes only counting |
| Rasid · رصيد | balance | many apps use it |

Until confirmed, the name appears in one configuration constant and no store identifiers are fixed.

## 2. Logo
- Mark: [brand/mark.svg](../brand/mark.svg). Two brackets (hand-over: from one keeper to the next) around the goods.
- One-colour: [brand/mark-mono.svg](../brand/mark-mono.svg) (set `color`; white on dark).
- Clear space: the width of the inner square on all sides. Minimum 24 px on screen, 8 mm in print (use the one-colour version on thermal receipts).
- Do not rotate, recolour the parts separately, or add effects.
- **Not yet made:** wordmark and lockups (Arabic and English), light/dark lockups, desktop and mobile icon exports. They follow name confirmation. The licence admin app will use the same mark on an ink background so it is never mistaken for a customer app.

## 3. Colour
| Token | Light | Dark | Use |
|---|---|---|---|
| primary | `#0E4F4A` | `#6FC8BC` | actions, navigation |
| accent | `#F2A63B` | `#F2A63B` | highlight; never text on white |
| background | `#F6F8F7` | `#0F1716` | page |
| surface | `#FFFFFF` | `#172321` | cards, tables |
| ink | `#10201F` | `#E6EFED` | text |
| muted | `#52625F` | `#9DB0AC` | secondary text |
| success | `#1B7A43` | to define | approved |
| warning | `#8A5A00` | to define | pending, review |
| danger | `#B3261E` | to define | rejected, shortage |
| info | `#1F5FA8` | to define | sync |

Measured contrast: primary/white 9.4, ink/background 15.8, muted/background 6.0, accent/ink 8.2, dark ink/surface 13.8. All status colours are at least 5.3 on white. Status is always icon + word, never colour alone.

## 4. Typography
IBM Plex Sans Arabic and IBM Plex Sans (SIL Open Font License), bundled in the apps and embedded in PDFs; no runtime downloads.
Scale: 12 · 14 · 16 (body) · 20 · 24 · 32. Weights 400, 500, 600. Tables use tabular figures. Arabic line height 1.6.
Numerals: Western digits (0-9) by default with a setting for Arabic-Indic.

## 5. Layout
4 px spacing base (4, 8, 12, 16, 24, 32, 48) · radius 6 (inputs), 10 (cards), 16 (sheets) · 1 px borders, shadows only on floating layers · desktop 12-column with a side rail that mirrors in RTL · touch targets ≥48 px · table rows 40 px comfortable, 32 px compact.

## 6. Icons and illustration
Material Symbols Rounded (Apache 2.0), one weight. Direction-bearing icons mirror in RTL; barcodes, numbers and the logo never do. Empty states use simple two-colour line drawings, no stock characters.

## 7. Components
Specified and built once in `packages/design_system` in Phase 2: buttons, inputs, dropdowns, date pickers, dialogs, bottom sheets, data grid, cards, and empty, loading and error states. No screen defines its own colours or text styles.

## 8. Documents
Invoices, receipts and reports carry the **customer's** business name and logo first; the product mark is a small footer. Layouts: A4 and 80 mm thermal, both directions.
