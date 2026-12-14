# Application audit

December 2026, on branch `redesign/brand-v2` from `ccc6902`. How each item was handled is in [IMPLEMENTATION_LOG.md](IMPLEMENTATION_LOG.md).

**State before:** analysis clean, all unit tests and both desktop runs passed. The rules, encryption, signatures and ledgers were sound. The problems were in what people see and in functions that had no screen.

Severity: **A** blocks work or misleads about money or stock · **B** costs time or causes mistakes · **C** polish.

## Functions
| # | Sev. | Found | Now |
|---|---|---|---|
| 1 | A | Manager, accountant and storekeeper exist with permissions, but **no screen could create them**, so everyone would share the owner's account and the audit log would name one person | fixed |
| 2 | A | No way to set a new password for anyone, or change one's own. A representative who forgot it was locked out for good | fixed |
| 3 | A | The phone accepted an end-of-day with the cash left blank, or products uncounted, as if zero | fixed |
| 4 | A | Too little cash in the box was reported as "that value is not valid" | fixed |
| 5 | B | Invoices showed no customer and could not be opened | fixed |
| 6 | B | Phone receipts named our product, not the customer's business | fixed |
| 7 | B | Stored codes shown as text: movements, statements, audit, licence type, payment method | fixed |
| 8 | B | "Not enough stock" when there was enough in loose pieces but no batch held whole cartons | fixed: says so |
| 9 | B | An unknown barcode on the phone did nothing at all | fixed |
| 10 | B | Leaving a half-made invoice lost it without asking | fixed |
| 11 | B | Vouchers of archived customers failed to show a name; archived customers could not be found or restored | fixed |
| 12 | B | A retried payment could create its category twice | fixed |
| 13 | B | Long lists of products and customers in plain dropdowns | fixed: searchable |
| 14 | B | Notifications listed problems but led nowhere | fixed |
| 15 | B | Administrator: each letter typed into a request raised a passing error | fixed |
| 16 | B | Administrator: no sign of licences about to end | fixed |
| 17 | C | Text controllers never released, some holding the signing passphrase | fixed |
| 18 | C | Backup and audit pages read the database again on each rebuild | fixed |

## Look and use
| # | Sev. | Found | Now |
|---|---|---|---|
| 19 | B | Carton mark and green palette could belong to any delivery company; three applications nearly alike | new identity |
| 20 | B | Every page was a column of similar cards, with little on a large window | ruled tables, side navigation |
| 21 | B | The phone opened on figures, not on the next customer | next customer first |
| 22 | B | The main actions on the phone scrolled away | fixed bar at the bottom |
| 23 | B | Amounts without thousands separators | fixed |
| 24 | B | Dates and numbers reversed inside Arabic lines in places | isolated |
| 25 | C | No way to check a typed password | reveal button |
| 26 | C | Administrator: light only, informal wording | dark mode, standard Arabic |
| 27 | C | Default window at its minimum size; white flash on start in dark mode | fixed on macOS, Android and iOS; Windows unverified |

## Found and left
| Found | Why |
|---|---|
| A phone downloads a full copy each time, not changes | works; needs measuring with a large catalogue first |
| Photos on the computer are not encrypted | a security decision with a cost in speed and backups |
| Backups are never deleted | deleting needs the owner's rule |
| Reports draw the first 300 rows on screen; PDF pages are pictures | the file has all rows |
| No editing of routes' visiting order by dragging, no bulk import | new functions, not defects |
| Product names have one language on documents | a business decision |
