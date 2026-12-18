# Redesign report, December 2026

Branch `redesign/brand-v2`. Details: [inventory](APP_INVENTORY.md), [audit](APP_AUDIT.md), [plan](IMPROVEMENT_PLAN.md), [log](IMPLEMENTATION_LOG.md), [identity](BRAND_IDENTITY.md), [design system](DESIGN_SYSTEM.md).

## Result
One identity and one set of components across the three applications, every screen rebuilt on them, and 27 findings handled. The most important were not visual: staff other than the owner could not be created, and a forgotten password could not be replaced.

## Checked
| Check | Result |
|---|---|
| `flutter analyze`, whole workspace | clean |
| Unit tests | domain 8, data 49, server 9, licence format 3, design system 2, representative 23, licence administration 15: all pass |
| Desktop in its real window | first run (with staff and passwords), business day and every page: all three pass |
| Representative on the iPhone simulator | a full day passes: pair, load, visit, sell, collect, return, expense, sync, answer, hand over; then the main screens in English and with text at 150 % |
| License Administration on the simulator | issue a licence that the desktop accepts: passes |
| macOS release build | made |
| Android | debug builds of both applications made; **not run** on a device or emulator |

The macOS release and Android builds were made before the last small fixes to the phone and to the sign-in pages. The desktop and License Administration runs came before the last phone-only fixes; everything else ran after them.

## Not checked
Windows (never built), real phones, camera, share sheet, printers, Wi-Fi discovery, tablets and large data.

## Needs the owner
A Windows computer or build service · a trademark check of the name and the new mark · the real signing key.
