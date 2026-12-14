# Brand identity

How to build with it: [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md). The values in code are the source: `packages/design_system/lib/src/tokens.dart` and `brand.dart`.

## Idea
**Khazanti · خزانتي** means "my cabinet". A warehouse, a van and a cash box are all cabinets: things go in, things come out, and every one has to be where the book says it is.

> **كل شيء في مكانه** · Everything in its place

The name is kept. The owner chose it, and it carries the idea. What changed is everything drawn around it: the carton mark and the greens could have belonged to any delivery company.

| | |
|---|---|
| For | owners, storekeepers and representatives of Egyptian distribution businesses |
| Character | orderly, exact, calm, local |
| It is not | playful, futuristic, or a generic dashboard |
| Promise | the book and the shelf agree |

## Mark
The letter **خ** drawn in square Kufic, as an open cabinet. Its dot is **the item in its place**, and it is the only part that carries colour.

| Application | Tile | Letter | Dot |
|---|---|---|---|
| Desktop | ink | white | mango |
| Representative | mango | ink | white |
| License Administration | white | ink | faience |

A phone that holds two of the applications shows at a glance which is which.

Files are in [`brand/`](../brand): `mark.svg`, `mark-representative.svg`, `mark-license-admin.svg`, `mark-mono.svg` (one colour, for thermal paper), `wordmark.svg`, `lockup-light.svg`, `lockup-dark.svg`. All are outlines; no font is needed. Platform icons are rendered by `packages/design_system/tool/render_icons.dart`.

- Clear space: the size of the dot, on every side. Smallest size: 16 px on screen, 6 mm in print.
- The mark is a letter. It **never mirrors**, in either language.
- Do not recolour the letter, add a gradient or shadow, or move the dot.

## Colour
| Name | Value | Where it comes from | Use |
|---|---|---|---|
| Ink | `#0A2E38` | ledger ink | side navigation, the one headline panel |
| Faience | `#0B6271` | glazed tile | actions, links, selection |
| Mango | `#FFB224` | the fruit crate | the dot, progress, the one next step on an ink panel |
| Paper | `#FFFFFF` | the page | surfaces |

Mango is never text on white: it does not have the contrast. State colours (good, warning, bad, information, quiet) are separate from the brand, and always come with an icon and a word.

## Type
IBM Plex Sans Arabic for both scripts, 400, 500 and 600, bundled in the applications and embedded in PDFs (SIL Open Font License). Western digits everywhere, with tabular figures.

## Shape: the ledger
The interface is a ruled book, not a wall of cards.

- **Ruled lines** separate rows. A total has a stronger rule above it.
- **The margin line**: a thin line parts the first column of a table from the rest, as a bookkeeper rules it.
- **The bowl**: the one deep corner of the خ. It appears on ink panels, on the empty-state tile and on a customer's stop number, at the corner where a line of text ends. It is nowhere else.
- No gradients, no blur, and no shadow except on what really floats.

## Icons and empty states
Material outlined icons; filled when selected. Icons that show direction mirror in Arabic. An empty state is an icon in the bowl tile, one sentence on what belongs there, and the action that puts it there. There are no stock illustrations.

## Motion
Short and only to explain a change: 120 ms for a state, 220 ms for something that enters. Nothing moves on its own, and the system's "reduce motion" is respected.

## Voice
Plain standard Arabic, and English of the same register. Say what happened, then what to do.

| Not | But |
|---|---|
| حدث خطأ (INSUFFICIENT_FUNDS) | الصندوق لا يكفي |
| Are you sure? | Leave the invoice? The products you added will not be kept. |

## On paper
Receipts and vouchers carry the **customer's** business name, never ours, in pure black.

## Legal checks still open
Done on 2026-12-13, before this redesign, for the name only:

| Check | Result |
|---|---|
| Apple App Store (EG, SA) | applications with the same or a very close name exist, mostly wardrobe and shopping |
| khazanti.com | already registered |
| khazanti.app | no DNS records; confirm with a registrar |
| Google Play, trademark registries | **not checked** |

The new mark has not been compared with registered marks. Have a trademark agent check both name and mark (Egypt and export markets, classes 9 and 42) before paying for anything that carries them.
