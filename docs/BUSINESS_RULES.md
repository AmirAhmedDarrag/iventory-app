# Business Rules

**Status: sections 1 and 9 and the stock rules are implemented on the desktop (Phase 3); selling rules (§7) run on the phone (Phase 5); the goods side of receipt (§3) happens on upload (Phase 6); approval and settlement are still design.**
Rules marked **[DECIDE]** are defaults chosen by the engineering side that the product owner should confirm. They are collected at the end.

## 1. Money, quantities, rounding
- Money is stored as integer piasters. No floating point anywhere.
- Quantities are integers in the product's **base unit** (the smallest sellable unit; grams for weighed goods). Each other unit has an integer factor (carton = 24 pieces).
- Tax and discount rates are basis points.
- Rounding is half-up, per invoice line, after discount and then after tax. The invoice total is the sum of line totals, so it always matches the printed lines.
- One currency per installation (default EGP). Multi-currency is out of scope. **[DECIDE]**
- Prices are tax-exclusive; tax is added per line. A tax-inclusive option is not in the first release. **[DECIDE]**

## 2. The three separate facts
Every field operation has three independent states. Code must never collapse them.

| Fact | Question it answers | Set when |
|---|---|---|
| Transfer | Has the desktop durably stored it? | Sync acknowledgment |
| Physical custody | Where are the goods / whose hands hold the cash? | On receipt (goods already moved in reality) |
| Financial posting | Does it count in accounts? | On approval only |

## 3. Posting matrix

| Operation | On receipt (not yet approved) | On approval | On rejection |
|---|---|---|---|
| Sales invoice | Goods: representative → customer. Invoice `pending_review` | Invoice `posted`; customer account +total | Invoice `rejected`; goods stay with customer; delivery becomes `exception` (§4) |
| Collection | Representative is recorded as holding the cash (from the operation itself; no ledger entry) | Customer account −amount; representative custody cash account +amount | Nothing posts; the cash question goes to settlement as a discrepancy |
| Customer return | Goods: customer → representative `quarantine` | Customer account −credit; goods move to the approved condition's bucket | Goods stay in `quarantine` until resolved (hand back to customer, or write off) |
| Expense | Nothing | Representative custody cash −amount | Representative still accounts for the cash |
| Daily settlement | Nothing | Cash: custody → cashbox (actual counted). Stock: returned goods representative → warehouse. Discrepancies resolved | Settlement reopened |
| New customer request | Customer `pending_approval`, usable for cash sales only **[DECIDE]** | `active` | `blocked`; existing invoices follow their own review |
| Visit, note | Stored directly; no approval | — | — |

- The cashbox only ever receives money through an approved settlement or an office receipt.
- Sellable warehouse stock only increases after an approved, inspected return is handed back.
- A `sellable` returned item stays in the representative's `quarantine` until approval; after approval it is representative sellable stock and can be handed back at settlement. **[DECIDE]** whether representatives may resell it the same day (default: no, not before approval reaches the device).

## 4. Rejected invoice for delivered goods
Rejection never erases the delivery. The invoice goes to an **exceptions queue** and must be closed by exactly one of:
1. a corrected invoice (new document that references the rejected one);
2. recovery of the goods (`sale_recovery` movement, customer → representative);
3. charging the representative;
4. write-off with a stated reason.

The trip's settlement cannot be approved while its exceptions are open.

## 5. Corrections
- A submitted operation is immutable. Review never edits it.
- Posted documents are never edited or deleted; they are cancelled by a **reversal** document that writes opposite ledger entries. One reversal per entry.
- Every correction is linked to the original in `operation_revisions` with user, time and reason.

## 6. Approval Center
- Actions: approve, reject (reason mandatory), request clarification, flag for investigation.
- Flagged and clarification items cannot be approved until returned to review.
- A user cannot approve a correction they created themselves when a second approver exists. **[DECIDE]**
- Server revalidation produces **warnings** (price outside rules, discount above limit, credit limit exceeded, missing attachment, stale data) that the approver sees. It does not silently fix or drop anything.
- An operation that cannot be applied without breaking an integrity rule (e.g. more goods sold than the representative holds) becomes `conflict`. It is stored, visible, and posts nothing until a person resolves it.

## 7. Selling rules
- Price precedence: promotion → customer-specific price → quantity tier → list price. The source is stored on the line. **[DECIDE]**
- The invoice stores a full snapshot (name, unit, factor, list price, unit price, discount, tax rate).
- A representative cannot exceed their discount limit or sell below the minimum selling price; the device blocks it and the desktop rechecks.
- Credit sales require the representative's credit permission and `posted balance + unsynced local invoices + this invoice − unsynced local collections ≤ credit limit`. The device can only know what it last synced; the desktop warns on excess.
- The device never lets sellable stock go below zero.
- Buy X Get Y free items are separate lines with `is_free`, and they move stock like any other line.
- Batches are picked first-expiry-first-out by default; expired batches cannot be sold.

### On the phone (implemented, Phase 5)
- Cash handed over with an invoice is recorded on the invoice, not as a separate collection.
- A line is taken from batches in whole units. If cartons cannot be filled from single batches, sell by the piece.
- A return against a phone invoice credits what was charged. Without an invoice it credits today's price. **[DECIDE]**
- A visit that did not end in a sale needs a reason.
- Expense categories: fuel, meals, fees and tolls, repairs, other. There is no screen to change them yet.

### Demo of the phone application (implemented)
- Offered only on the pairing screen, so a paired phone never shows it. The business is named as a sample on every receipt.
- It runs on its own databases in memory and follows the same rules as real work. Leaving, signing out or closing the application erases it, photos included.

### On receipt (implemented, Phase 6)
- A sale or return that the ledger cannot take (not enough stock with the representative, unknown customer or batch) is stored as `conflict` and moves nothing.
- A new customer request creates the customer as `pending_approval`; visits are recorded directly.
- A load confirmation from the phone is the representative's acknowledgment after handover. It moves nothing.

### Trips and loading (implemented, Phase 4)
- A representative has one open trip (loading, on the road or returned) at a time.
- Adding a product to a load reserves it, earliest expiry first. Reserved stock cannot be transferred, set aside or written off.
- Only what was loaded moves at handover; anything short needs a reason and becomes available again. A manager override instead of the representative's signature needs a reason.
- Loading more while on the road creates a new load order.
- A trip can be cancelled only before goods are handed over. Afterwards it is returned, unsold goods are taken back, and it is closed.
- Desktop numbers: `TRP-`, `DSP-`.

### Invoices from the office (implemented)
- **Prepared for a trip.** The office makes out a customer's invoice before the trip and prints it on A4. It takes an `INV-` number, moves nothing and owes nothing. Its goods can be added to the load in the same step. The representative delivers it from the phone, with fewer or other quantities if needed; it is then an ordinary invoice awaiting approval, under the printed number. The approval card shows any difference from what was prepared.
- **Sold at the office.** An invoice to any customer, without a trip or representative, by someone who may manage finance. It is posted at once: goods leave the warehouse earliest expiry first, the paid part enters the cashbox or bank, the rest goes on the customer's account. The credit limit is enforced, not only warned about. Reversing it brings back goods, cash and account together.
- **Heading.** The business name, a line under it and a logo are entered at first run and can be changed later by the owner. They head invoices, receipts and vouchers, on the desktop and, after a sync, on the phones. Invoices can also name the warehouse.

### What phones of office users enter (implemented)
- The administrator chooses for each user: entered on arrival, or after approval. Who may approve never waits. Transfers, goods set aside or written off and counts wait by their own rule and are not held twice.
- An approved entry is made by the person who entered it, with their present permissions and the date they entered it. One that no longer fits (stock gone, record deleted) stays until it does, or is rejected with a reason.
- Two people changing one record: different fields are both kept; the same field, to different ends, waits for someone to choose. A product's units and prices are one field.
- A count is of the balance seen when it was opened. If the goods moved before it arrived, it waits for approval, and the difference is applied to the balance of that moment.

### One account (implemented)
A person has one account, whether they buy, sell, or both. The balance is what they owe
us; below zero it is what we owe them. Someone who owes 1,000 and is owed 400 owes 600.
Sales, purchase returns, money paid to them and notes from them raise it; purchases, sale
returns, money received and notes to them lower it. "Owed to us" is the sum of the
balances above zero, "we owe" the sum of those below. The opening balance is one figure
with a side.

| Note | Side | Owes 1,000, note of 100 | Is owed 1,000, note of 100 |
|---|---|---|---|
| From a customer | debit | owes 1,100 | is owed 900 |
| To a customer | credit | owes 900 | is owed 1,100 |

A note moves no cash box. Without the permission for purchases a user sees the balance,
with purchases as one figure. Two entries for one person are joined only by someone who
may manage both customers and purchases, one pair at a time.

### Where the representative was (implemented)
Every operation recorded on the phone carries the phone's place at that moment, signed
with it. With the location off, not allowed or only approximate, nothing is recorded. The
phone is asked only while something is being recorded, never in between. Where no new
place can be measured, one up to ten minutes old is used and its age is shown. The office
is told when another app faked the place; it decides what to do. An answer to the
office's question carries none.

### Returns at the office (implemented)
- A customer's return is posted at once: the goods enter the chosen warehouse as sellable, damaged or expired, the customer is credited, and what is paid back leaves the cash box. A return to a supplier takes the goods out at the warehouse's average cost and lowers what is owed to them.
- Either may name its original invoice. Then no more comes back than is left of it, only what was on it, and a sale's goods return at the cost they left at. Without one, the price is what was last agreed with them, and can be changed.
- An invoice with a return against it is neither undone nor changed until the return is undone.
- A discount on the whole invoice is shared out over its lines by their value; the last lines take the rounding.
- A purchase that is changed keeps what was paid on it; the payment is corrected as a voucher.

### Entering data from Excel (implemented)
- One example workbook, with a sheet for each kind of record: warehouses, suppliers, products, stock received, users, representatives, customers, routes, trips, loads, prepared invoices, sales, receipts, payments, stock movements and counts. Each person sees only the sheets their role may enter.
- The whole file is checked first, with the same rules as the screens, and every problem is listed by sheet and row. It is entered completely or not at all, after a backup, and the audit log keeps the file's fingerprint.
- A product, customer or representative that already exists is updated; an empty cell leaves its value as it was.

## 8. Numbering
- Device documents: `<rep code>-<device code>-<type>-<counter>`, e.g. `R07-D02-INV-000123`. Unique without a network; a reinstalled phone gets a new device code so numbers are never reused.
- Desktop documents: `<type>-<counter>` from `document_sequences`, inside the posting transaction.
- Whether a gap-free single fiscal sequence or e-invoicing integration (Egyptian Tax Authority) is required is **[DECIDE]**; neither is designed here, and e-invoicing would need internet access.

## 9. Inventory valuation
Moving weighted average cost per product and warehouse, updated on receiving. Cost is copied onto each movement, so past profit does not change later. It is computed from the ledger (value held / quantity held); an empty warehouse keeps the last known cost. FIFO costing is not planned. **[DECIDE]**

Stock counts cover sellable stock. Posting applies the difference from the quantity recorded when the count opened, so movements made while counting are kept. Correcting the quantity of one product is a count of that one line, with the same rules: it waits for approval from someone who may not approve, cannot start while a count of that warehouse is open, and cannot go below what is reserved. Transfers take the earliest-expiry batch first.

## 10. Settlement equations
Per product and batch, for one trip:

```
expected = opening + additional loads − sold − returned to warehouse − damaged written off
           + recovered sales + approved sellable customer returns
```
Damaged stock still held by the representative and quarantined returns are listed separately, not hidden in `expected`.

```
expected cash = cash collected (incl. cash on invoices) − cash expenses + opening cash float
```
Bank transfers are excluded from expected cash. Any difference between expected and counted (cash or stock) creates a discrepancy row that needs an explanation **and** a resolution before approval.

A trip cannot be settled while the device reports unsent operations, and a settlement cannot be approved until every operation of the trip has been approved or rejected (otherwise expected cash would be incomplete).

## Forgotten sign-in of the owner (implemented)
- Only owner accounts are recovered, and only through the product owner's signed answer ([Licensing §12](LICENSING.md)). Office staff and representatives get a new password from the owner inside the application.
- A recovery code waits seven days for its answer and is used once. Recovery lifts a lock and is written to the audit log.

## 11. Licence expiry
See [LICENSING.md](LICENSING.md). Expiry never deletes data. Without a running licence the desktop shows only its activation page, with no grace period (owner's decision, 2026-12-14). Phones can still send their work, which is held until a licence is imported.

## Decisions to confirm
| # | Question | Default in this design |
|---|---|---|
| 1 | Currency and tax | Single currency EGP, tax-exclusive per line |
| 2 | Official e-invoicing required? | No |
| 3 | Sales to a not-yet-approved customer | Cash only |
| 4 | Resell approved returns same day | Only after the approval reaches the phone |
| 5 | Price precedence | Promotion → customer → quantity → list |
| 6 | Costing method | Moving weighted average |
| 7 | Second person required to approve own corrections | Yes, if two approvers exist |
| 8 | "Allowed device count" in a licence | Number of representative phones; one desktop per licence |
| 9 | Expired licence and field uploads | Accept and hold uploads; the desktop itself stays shut |

## Approval, posting and settlement (implemented, Phase 7)

**Approval.** Invoices, collections, returns, expenses and customer requests wait in the
Approval Center. Money is posted only by approval. The submitted operation is never
changed; each decision is a separate record with who, when and why. Rejecting needs a
reason. A flagged item, or one waiting for clarification, is returned to review before it
can be approved.

**Posting.**
- Invoice: the customer owes the total; what was paid with it reduces that and goes into
  the representative's custody account.
- Collection: reduces what the customer owes. Cash goes to custody, a transfer to the bank.
- Return: moves the goods from quarantine to sellable, damaged or expired as the approver
  chooses, and credits the customer. A return against an invoice waits for that invoice.
- Expense: taken from custody.
- Customer request: the customer becomes active, or blocked if rejected.

**Rejection and goods.** A rejected invoice does not move goods back: it is listed as an
exception until the goods are recorded as taken back, charged to the representative, or
written off. A rejected return stays in quarantine with the representative and is counted
at settlement.

**Cancellation.** A posted invoice is cancelled by an opposite entry on the customer's
account. Goods do not move; taking them back is a return.

**Settlement.** The representative can count at the end of a trip and send the count and
cash from the phone. It appears in the Approval Center; the office checks it, corrects it
if needed, and settles the trip, which approves it. The office can also settle without it.
Settlement needs a returned trip and nothing undecided or in exception. It compares
expected goods and cash with what was counted. Every difference needs an explanation and
a choice: charge the representative, write off, carry forward, or counting error. Charged
goods are valued at average cost. Counted goods go to the warehouse, counted cash to the
cashbox, and the trip closes. A trip with nothing outstanding can be closed without a
settlement.

**Clarification.** The question reaches the phone with the next sync; the
representative's answer returns the operation to review.

**Stock changes.** Counts, transfers, setting goods aside and write-offs by someone who
may approve (owner, manager) apply at once. Anyone else's wait in the Approval Center and
change nothing until approved. The accountant may approve but not start them; a
storekeeper may start but not approve. A waiting change holds no stock, so it can be
refused at approval if the goods are gone by then.

**Reversal.** Receipts and payments are reversed by an opposite entry, never deleted. Cash
a representative has already handed over comes out of the main cashbox.

**Printing.** Invoices, collection and return receipts on the phone, and receipt and
payment vouchers on the desktop, are saved or shared as PDF and printed from there.

**Not built.** Cash paid with an invoice is not reversed with the invoice (the customer is
left in credit). The apps do not talk to a printer directly.
