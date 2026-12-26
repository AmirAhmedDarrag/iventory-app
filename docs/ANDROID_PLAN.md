# The whole program on Android: plan

**Status, 2026-12-26: all five stages are written. Stages 4 and 5 were tried on macOS at phone size only, not yet on a real phone.** Asked for: every feature of the desktop on an Android phone, screens made for a phone, synchronisation with the desktop, and approval of what phones send. Android only, as an APK. The representative app stays as it is.

## How it would work
- The desktop stays the main copy. The phone keeps its own encrypted copy, so it opens and works without a connection.
- A user of the desktop signs in on a paired phone with the same username, password and permissions.
- What is entered on the phone is saved there at once and kept in a queue, signed by the phone. On the same Wi-Fi as the desktop, the queue is sent and the desktop carries out each entry again by its own rules, as that user. The phone then takes a fresh copy.
- Per user, the administrator chooses: entries are accepted on arrival, or wait on Approvals. Whoever may decide approvals can do it from the desktop or from their phone.
- An entry the desktop cannot accept (the stock was sold meanwhile) is not lost: it waits on Approvals with the reason, and the phone shows it.
- The phone's copy leaves out what the user may not see, and everyone's password.

## What exists, and what is missing
| Part | Now | Needed |
|---|---|---|
| Rules and calculations | `packages/data` runs the desktop | the same code on the phone |
| Pairing, encrypted connection | for representatives and office users | done |
| Signed queue, retry | for representatives and office users | done |
| Kinds of entry sent | everything but users, phones, settings, Excel, backup and licence | done |
| Copy sent to the phone | everything the user may see | done |
| Approvals | any entry, from the desktop or a phone | done |
| Screens | laid out for a phone | camera for barcodes |

A paper made on a phone carries the phone's own number series (`INV-D03-000001`), the same on both sides.

## Stages, each ending in an APK
1. **It opens on Android.** The present code built for Android with its encrypted database, on sample data. Settles which Flutter version builds it: this branch uses 3.19 for Windows 7.
2. **Screens for a phone.** Every page at phone width, in Arabic and English.
3. **Reading.** Office users pair and sign in; the phone takes a copy by permission and works offline.
4. **Entering.** Sales, purchases, money, customers and products are entered offline and sent.
5. **Approvals and the rest.** Waiting entries, deciding from the phone, stock counts, transfers, trips, conflicts, and the tests of lost connections.

## Stages 1 and 2 as built
- The same application (`apps/desktop`) gained an `android/` folder, built with Flutter 3.19.5. Package `com.khazanti.office`, Android 6 or later, ARM phones only.
- The encrypting SQLite library (2.7.1) was taken from the representative app's own package 1.3.2; Windows builds use 2.8.0.
- The first trial opened on invented data with four sample people. Stage 3 removed all of it from the application.
- On a phone: bottom navigation with a "new" button, tables as cards, forms as full pages, invoices with the total and the button always in view, papers shared or opened through Android.
- Not offered on the phone: licence, backup and restore, Excel entry, pairing phones, the local server.
- Tried on the phone at that stage: opening, signing in, a sale posted and still there after closing, the share list and the list of PDF readers, a report to Excel, the back button. Nothing was sent or printed.
- Building: run `flutter pub get` (3.19.5) after a fresh checkout. `flutter build apk --no-pub` alone leaves out the list of plugins, and the application stops on "Unable to establish connection on channel".
- Signed with a debug key: it cannot be published, and a later signed build will not install over it.

## Stage 3 as built
- On the computer, "Users and permissions": each person signs in from the computer, the phone, or both, and "Pair a phone" shows a code beside their name. The phone that used it appears there to be approved.
- On the phone: scan or paste the code, compare the fingerprint, wait for approval, sign in. No account exists on it until then.
- The copy holds what the user may see and is replaced whole. A bar on every page says when it was read, and brings a new one; new data that arrives by itself waits for a tap, so the page being read does not jump.
- Without the network, whoever signed in last on that phone can sign in and read. The first sign-in needs the computer.
- For viewing only at that stage. Entering came with stage 4.
- Photos sent by representatives stay on the computer.
- The phone and the desktop must be of the same database version. A desktop older than this one cannot pair office phones.
- Tried on the owner's Samsung S23 on 2026-12-26 with a temporary office of invented data: pairing with a typed code, a wrong password, signing in, ten pages, a customer arriving by itself, signing in while the computer did not answer (under 24 seconds), fewer permissions, suspending, revoking, unpairing. The camera was not tried. Everything was erased from the phone afterwards.
- The code is read by ZXing 3.5.0 (Apache 2.0), kept in `android/app/libs` with its licence.

## Stage 4 as built
(Built and tried on macOS at phone size, against a real local server; not yet tried on the S23 for this stage — it was not connected.)

- Entered from the phone: sales, sale returns, purchases and purchase returns; the six vouchers and the items of petty cash; customers, suppliers, opening balances, and one shop as both; products with their units, categories and brands. New, changed and deleted, by the user's own permissions.
- Everything is carried out on the phone at once and kept in its queue, in one step: both or neither. When the desktop can be reached the queue goes in order, 20 at a time, each entry signed by the phone; otherwise it waits, also after the application is closed.
- The desktop checks the signature and carries the entry out again by its own rules, as that user with the permissions they have at that moment. The same entry sent twice is recorded once. Prices are fixed as the phone showed them.
- After sending, the phone takes a fresh copy, and puts back on top of it whatever is still waiting.
- The bar on the first line says how many wait and how many were refused. A tap lists everything entered on this phone with its state; for a refused one the reason, "Send again" and "Give this up". What was refused no longer counts on the phone.
- On the computer a message says whose phone entered something, unless an invoice is being typed.
- If the desktop is put back to an older backup, the phone sends again what it had taken (the last 100 it keeps); what the desktop still has is not entered twice.
- If the desktop's licence has ended, the entries stay on the phone until it runs again.
- Revoking a phone, or stopping its user, erases it with whatever it had not sent. Suspending it does not. Cancelling the pairing from the phone warns first.
- A phone whose database was lost begins its numbers again with a letter after its code, so that none comes twice.
- The desktop and the phone must both be this version: a desktop made before this stage answers that the versions differ.

## Stage 5 as built
(Built and tried on macOS at phone size, against a real local server; not yet tried on the S23.)

- **Waiting, by user.** "Users and permissions" has "What they enter on the phone": entered at once, or waits for approval. New users, and those there already, are "at once". Whoever may approve never waits. What the program already holds for approval (transfers, goods set aside or written off, counts) is not held twice.
- **Approvals**, on the computer and on the phone of whoever may approve: one card for each entry with who entered it and when, the goods with their quantities and prices, or how the record was and what is asked for. Approve, or reject with a reason.
- Approving carries the entry out as the person who entered it, by what they may do at that moment, dated when they entered it. If it can no longer be done, the reason is said and it stays.
- Approving on a phone works without the network too; it is carried out when it reaches the computer. If somebody else decided first, theirs counts.
- The person's phone shows what waits, what was approved, and what was rejected with the reason. Until it is decided they can take it back. It counts on their own phone meanwhile, and leaves it if rejected.
- **What the desktop cannot enter** shows on Approvals with its reason: "Enter it now" tries again, for instance after goods have come in.
- **Conflicts.** Each change carries the record as the phone had it. Two people who changed different parts are both kept. The same part, to different ends: the later one waits on Approvals, which shows how it was, how it is now, and what is asked for. The units and prices of a product count as one part.
- **Counts** are against the balance the phone showed when the count was opened. If goods moved since, the count waits for approval whoever made it, and the card shows the balance now.
- **Trips** by the rules of the desktop: planning, load, barcode, handover, coming back, goods taken back, settlement, prepared invoices, routes. Two people scanning onto one car add up. A corrected quantity, a handover or a settlement made on figures that have changed since is a conflict.
- What a representative sent is approved, rejected, held or returned to review from the phone as well. Its photos are on the computer only.
- **Lost connections** (`apps/desktop/test/phone_link_test.dart`): the line cut after the desktop stored but before it answered, a network that goes silent, a cut between two sendings, a cut while a decision arrives, and sixty rounds broken off at random points with two phones and the desktop all working. Both sides end the same, each entry once.
- Done on the computer only: users, phones, the heading of papers, one's password, licence, backup, Excel.
- What a user sent before they were stopped stays on Approvals to be decided.

## Limits
- Synchronisation needs the phone and the desktop on one network, with the desktop open. From outside it would need a server on the internet, which the requirements rule out today.
- Restore, licence and Excel entry stay on the desktop unless asked for.
