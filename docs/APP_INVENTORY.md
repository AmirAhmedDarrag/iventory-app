# Application inventory

What exists, where it is, and how far it was checked in the redesign of December 2026.

**Checks:** **R** an automated run of the real application (macOS window or iPhone simulator) opened the screen and did its main work there, not necessarily every action · **S** its screenshot was looked at · **U** its rules have unit tests · **–** not exercised on a running application.

## Structure
| Part | What it is |
|---|---|
| `apps/desktop` | Windows and macOS, the office and warehouse (Riverpod) |
| `apps/desktop` on Android | the whole program for office users, paired with the desktop, works offline; a trial build signed with a debug key; see [the plan](ANDROID_PLAN.md) |
| `apps/representative` | Android and iOS, the field, works offline |
| `apps/license_admin` | Android and iOS, the product owner only, Arabic |
| `packages/domain` | roles, money, units, invoice arithmetic |
| `packages/data` | encrypted SQLite for both sides and every business rule |
| `packages/protocol`, `packages/server` | signed messages and the local HTTPS server |
| `packages/license_format` | signed licence files |
| `packages/design_system`, `packages/l10n` | identity and components; every string |

There is no cloud service, analytics, advertising or push messaging. Data stays on the customer's computers and phones.

## Desktop
Pages open by each user's own permissions, chosen by the owner on "Users and permissions"; a role (seller, storekeeper, accountant, manager) only fills them in to start with. The owner opens all; users and settings are the owner's alone. Changes and reports are refused by the data layer; what a page only shows is held back by the page.

| Place | What can be done | Checks |
|---|---|---|
| First run | business name, line under it, logo, owner, recovery passphrase; or restore a backup | R S U |
| Sign-in | growing lock after wrong passwords | R S U |
| Recover sign-in | code for the product owner, answer by file or paste, new password | R S U (file dialog –) |
| New (every page) | sale, purchase, money from a customer, to a supplier, general vouchers; F2 to F8 | R S (keys –) |
| Invoice page | sale, purchase or trip invoice, new or corrected: find by typing, units, below-cost notice, payment, three figures | R S U |
| Home | find a customer, supplier or product; large buttons; today's money, cash, what is owed, what waits, trips on the road, sales chart, best sellers, low stock, expiring | R S U |
| Purchases | goods received at cost: totals, chart, top suppliers and products, receipts to open and correct | R S U |
| Sales | totals, collections, returns, chart, top customers and products, invoices to open | R S U |
| Approvals · Pending | warnings, history, photos, approve, reject, ask, flag | R S U |
| Approvals · Exceptions | resolve goods on rejected invoices | R S U |
| Approvals · Incoming | all that phones sent; retry a conflict | R S U |
| Distribution · Trips | create, stages, load by barcode, hand over, take back, custody, log | R S U |
| Distribution · Routes | customers in visiting order | R S U |
| Settlement | explain every difference, close the trip | R S U |
| Stock | balances, receive, transfer, set aside, write off, count, movements, batches | R S U |
| Finance · Cashboxes | balances and custody | R S U |
| Finance · Invoices | search, detail, print, reverse; sell to any customer; heading and logo of invoices | R S U (logo picker –) |
| Product movement | who bought it, each customer's invoices, every movement, period, print | R S U |
| Product valuation | cost on each purchase, average, lowest, highest, last, value held | R S U |
| Statement | customer or supplier, with products or values only, period, print | R S U |
| Distribution · Trip invoices | prepare, edit, cancel, print one or all | R S U |
| Enter from Excel | example workbook, check, enter; opened from the menu or from a page | R S U (file dialogs –) |
| Finance · Vouchers | six kinds: from and to a customer, from and to a supplier, general in and out; print, correct, reverse | R S U |
| Finance · Settlements | closed days | R S U |
| Products | units, prices, barcode, batches, edit, delete, archive and restore; categories, brands and units | R S U |
| Customers and suppliers | two lists; one shop may be both; statement, opening balance, block, edit, delete, archive and restore | R S U |
| Reports | seventeen, with range, Excel and PDF | R S U |
| Team and phones | representatives, selling terms, pairing, suspend and revoke | R S U |
| Backup | make, choose folder, restore | R S U |
| Audit log | search, integrity check | R S U |
| Licence | request, import, state | R S U |
| Account menu | language, appearance, own password, sign out | R U |
| Notifications | in the side navigation, each opens where it is dealt with | R S U |

## Representative
| Screen | What can be done | Checks |
|---|---|---|
| Pairing | scan or paste; compare fingerprint | R S U (camera –) |
| Demo | a whole day with sample data and no desktop, then leave | R S U |
| Waiting, sign-in | offline sign-in after the first | R U |
| Today | trip progress, next customer, sync, totals, targets, load to confirm | R S U |
| Customers | search, visiting order, balance | R S U |
| Customer | check in and out, sell, collect, return, history | R S U |
| New customer | held for the office's approval, cash sales only until then | U |
| Sale | search, scan, units, discount, price if allowed, part payment | R S U (camera –) |
| Collection, return, expense | photos, notes | R S U (camera –) |
| My stock | what is carried, movements | R S U |
| Records | what the office decided, answering its questions | R S U |
| Office invoice | see it on the customer, correct quantities, deliver under its number | R S U |
| Receipts | with the company's heading, on screen, PDF, share | R S U (share sheet –) |
| End of day | count and cash handed over | R S U |
| Account | language, appearance, sign out | R S |

## License Administration
| Screen | What can be done | Checks |
|---|---|---|
| Set-up, sign-in | owner account; restore from a backup | R S U (restore from its screen –) |
| Customers | search, add, edit, licences near their end | R S U (the near-end list: U) |
| Customer, licence | issue, renew, modify, transfer, revoke, history | R S U |
| Signed file | QR, copy, share | R S (share sheet –) |
| Recover a customer's sign-in | scan or paste the code, see whose it is, sign | R S U (camera –) |
| Signing key | create, build value, backup | R S U |

## Platforms
| Platform | State |
|---|---|
| macOS | release build made; all desktop tests run in the real window |
| iOS | both applications run on the iPhone 17 Pro simulator, iOS 26.5 |
| Android | debug builds of both applications made; **not run** on a device or emulator |
| Windows | built and tested by GitHub on Windows Server 2022: all tests, the three screen runs, and install, open and uninstall. Never run on an ordinary PC. Data in `%APPDATA%\Khazanti\Khazanti` |
| Real phones, tablets, printers, scanners, Wi-Fi discovery | not tried |
