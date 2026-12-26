# Design system

`packages/design_system` is the only place that defines a colour, a size or a text style. The three applications compose it. Why it looks as it does: [BRAND_IDENTITY.md](BRAND_IDENTITY.md).

```dart
import 'package:khazanti_design_system/khazanti_design_system.dart';

final k = context.k;         // colours of the current mode
final type = context.type;   // text styles
```

## Tokens (`tokens.dart`)
| Colour role | Light | Dark | Use |
|---|---|---|---|
| `page` | `#EEF2F2` | `#07191F` | behind everything |
| `surface` | `#FFFFFF` | `#0E252D` | sheets, tables, bars |
| `sunken` | `#F5F8F8` | `#12303A` | table heading, row under the pointer |
| `rule` / `ruleStrong` | `#D9E1E2` / `#8FA3A7` | `#21424C` / `#5D7A82` | hairlines / field borders, totals |
| `text` / `muted` | `#0E2A32` / `#4C6269` | `#E3EDEE` / `#9CB4B9` | |
| `action` / `onAction` | `#0B6271` / `#FFFFFF` | `#73D0D6` / `#042A31` | buttons, links |
| `actionGround` | `#DCEDEF` | `#153F49` | selection |
| `panel`, `onPanel`, `onPanelMuted`, `panelRule` | ink | deeper ink | side navigation, headline panel |
| `good`, `warn`, `bad`, `info`, `quiet` | ink + ground pair | ink + ground pair | state |

`KColors.print` is pure black on white, for paper.

| Group | Values |
|---|---|
| `Space` | 4 · 8 · 12 · 16 · 24 · 32 · 48 |
| `Radii` | 4 badge · 6 field · 8 card · 16 sheet · 32 bowl |
| `IconSize` | 16 · 20 · 24 · 28 |
| `Sizes` | touch target 48 · pointer target 40 · table row 44 · side navigation 232 / 72 · form 420 · reading 760 · page 1280 |
| `Breakpoints` | phone 600 · wide 1120 |
| `Motion` | quick 120 ms · normal 220 ms · zero when the system reduces motion |

Control sizes follow the platform: 40 with a mouse, 48 with a finger.

`test/theme_test.dart` checks 24 pairs of text and ground in each mode against 4.5:1. Add a pair when you add a colour.

## Components
| Component | For | Notes |
|---|---|---|
| `LedgerTable<T>`, `Col` | every desktop list | ruled, sortable, builds only visible rows, scrolls sideways instead of squeezing, totals row, empty state |
| `Panel` | a section | optional title and trailing action |
| `InkPanel` | the one headline of a screen | at most one |
| `Figure`, `FigureStrip` | numbers with a name | as many to a row as fit |
| `FactRow` | a name and its value | the value sits at the end and wraps |
| `StatusBadge` | state | always icon + word |
| `NoticeBar`, `ErrorText` | a sentence that must not be missed | announced by screen readers |
| `EmptyState` | nothing here | what belongs here and how to add it |
| `Waiting` | loading | appears only after a moment, so quick loads do not flicker |
| `SearchField` | filter while typing | has its own clear button |
| `FindField<T>` | one of many, by typing | lists nothing before the first letter; Enter takes the first, arrows move; may offer to add what was typed |
| `PasswordField` | secrets | reveal button |
| `Picker<T>` | one of many | a long list opens with a search box |
| `Segments<T>` | two to five views | |
| `FormPage` | sign-in and setup | on a wide window the brand takes the other half |
| `Paper`, `PaperHeading`, `PaperStamp` | receipts and vouchers | 80 mm, black only |
| `BrandMark`, `BrandTile`, `Wordmark`, `BrandLetter` | the identity | drawn in code, sharp at any size |
| `ThemeModeButton`, `BarButton` | bars | |

Patterns that belong to one application stay with it: `DeskPage`, `TabbedPage`, `FormDialog`, `SideNav` in the desktop's `screens/`; `FormScreen` and `ActionBar` in the representative's `field/common.dart`.

## Rules
1. No `Color(0x…)`, no bare font size and no bare radius outside this package. QR codes sit on `Palette.paper` in both modes, or scanners fail.
2. One filled button per view: the next step. The rest are outlined or text.
3. Destructive actions are text in `bad.ink` and ask first.
4. Use `start` and `end`, never `left` and `right`. Numbers, codes and dates inside Arabic are isolated with `code()`, `ltr()` or `money()`.
5. Every icon button has a tooltip, which is also its spoken name.
6. A form that fails says why beside its button and keeps what was typed.
7. Strings live in `packages/l10n`, always in both languages. The License Administration app is Arabic only.
8. An icon on a filled `IconButton` sets its own foreground; the theme's icon colour is for icons on paper.

## Changing the identity
- Colours and sizes: `tokens.dart`, then run the contrast test.
- Logo: the paths in `brand.dart` and the files in `brand/`, then `packages/design_system/tool/render_icons.dart` for the platform icons.
