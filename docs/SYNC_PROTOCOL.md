# Synchronization Protocol (v1)

**Status: implemented (Phase 6), with the differences below.**

- Download is one full response (`GET /sync/snapshot`). The change feed, cursor and `POST /sync/ack` of §3 and §7 are not built.
- Attachments: `GET /sync/attachments/{id}` returns the bytes stored (instead of `HEAD`).
- Operation types in use: `sales_invoice`, `collection`, `customer_return`, `expense`, `visit`, `customer_request`, `load_confirmation`.
- After a download the phone re-applies the stock movements the desktop has not recorded (unsent, or in conflict), so sold goods do not reappear.
- The device keeps the password in memory while signed in, to renew an expired session.
- Operations depending on a failed one are not specially flagged.

## Phones of office users
What they enter, and what is decided on it, is described in the [Android plan](ANDROID_PLAN.md).
- The phone asks for a copy at sign-in, every minute while it is open, and when "refresh" is pressed. It names the copy it holds, and gets nothing if that is still current.
- A copy is put in place whole or not at all, in one transaction. It carries the schema version; a phone of another version refuses it and asks for an update.
- It never carries passwords, keys, licences, settings the phone does not need, or attachments. What the user may not see is left out: whole tables, rows, or single columns such as costs.
- Changed permissions arrive with the next copy, and the phone closes the pages it had open.
- What is entered on it is carried out on the copy and queued in one transaction, then handed in on `/sync/entries` before the next copy is asked for, in order and signed. The ids of everything an entry makes are derived from its `opId`, and its paper numbers travel with it, so both sides hold the same records.
- The desktop runs the entry again through the same functions, as the user stands at that moment, and stores it with its answer. An accepted `opId` is answered from there; a refused one that comes again is tried again.
- After handing anything in, the phone takes the whole copy, so that what was refused leaves no trace in it, and repeats on it what still waits.
- On an epoch change it hands in again the last 100 the desktop had accepted.
- When its user's entries are to be approved, the desktop answers `held` and carries nothing out. Before each sending the phone asks how what is held or refused stands now (`/sync/entries/standing`). One that is held there no longer, because a backup was put back, is sent again.
- An approval carries the entry out as the person who entered it, by what they may do at that moment. Approving, rejecting and taking back are themselves entries when done on a phone.
- A change to a record carries the record as the phone had it. Fields that only somebody else changed since are left as they made them; the same field changed by both, to different ends, is refused as `conflict.<field>` and waits on Approvals, where it can be carried out over the change or rejected.
- A stock count carries the balances the phone counted against. If they are others by the time it arrives, it waits for approval, whoever counted.
- Loads are named by their trip. Scans add up; a corrected quantity, a handover and a settlement carry what the phone saw, and conflict when it has changed.

## 1. Model
- The desktop is the source of truth. Devices never merge reference data; they **replace** it from the server.
- Devices never edit server records. They submit **operations** (immutable facts). So most "conflicts" are rule violations found at review, not competing edits.
- Upload = transactional outbox (device) → transactional inbox (desktop). Download = desktop change log → device inbox.

## 2. Operation envelope

| Field | Notes |
|---|---|
| `opId` | UUIDv7, the idempotency key |
| `deviceId`, `representativeId`, `tripId` | must match the authenticated session |
| `deviceSeq` | strictly increasing per device, no reuse |
| `type`, `schemaVersion` | `sales_invoice`, `collection`, `customer_return`, `expense`, `visit`, `customer_note`, `customer_request`, `stock_discrepancy`, `load_confirmation`, `settlement` |
| `createdAt` | device clock; informational only |
| `payload` | UTF-8 JSON bytes, sent as base64 so the hashed bytes are exactly the stored bytes |
| `payloadSha256` | hex |
| `signature` | Ed25519 by the device key over `opId‖deviceId‖representativeId‖tripId‖deviceSeq‖type‖schemaVersion‖createdAt‖payloadSha256` (length-prefixed fields) |
| `attachments` | list of `{id, kind, sha256, size}` |

The device writes the business rows, the stock movement and the outbox row in **one SQLite transaction**.

## 3. Session sequence
1. Discover (mDNS `_khazanti._tcp`, saved address, or manual IP) and verify the pinned certificate.
2. `POST /auth/session` — device signs a server nonce; receives a short-lived token.
3. `GET /sync/hello` — server returns `serverEpoch`, protocol versions, server time, device status.
4. **Upload first**: `POST /sync/operations` in batches (≤100 operations or ≤1 MB), ordered by `deviceSeq`.
5. Upload attachments (resumable chunks).
6. **Download**: `GET /sync/changes?cursor=N` pages; apply each page and save the cursor in one transaction.
7. `POST /sync/ack` with the applied cursor and the count of operations still unsent.

Uploading first means the reference data downloaded afterwards already reflects the uploads.

## 4. Acknowledgments
The desktop answers **per operation**, and only after its transaction has committed (`synchronous=FULL`):

| Result | Meaning | Device action |
|---|---|---|
| `received` | stored now | mark received |
| `duplicate` | same `opId`, same hash, already stored | mark received; same answer as before |
| `rejected_transport` + code | malformed, bad signature, wrong device, unsupported version | mark failed, show error, keep the data |
| `tampered_duplicate` | same `opId`, different hash | stored nothing; security event logged |

A sent request with no response is **unknown**, not failed: resend. Idempotency makes that safe.

Business-rule violations are **never** a transport rejection. The goods have already moved; the operation is stored and goes to review or `conflict`.

## 5. States
Transfer state (device): `pending → uploading → received | failed`.
Review state (desktop, mirrored to device): `received → under_review → approved | rejected`, with `clarification`, `flagged`, `conflict` as side states.
"Synced" in the UI means `received`. It never means approved.

## 6. Retry
Exponential backoff with jitter: 5 s, 15 s, 45 s, 2 min, 5 min (cap). Reset when the desktop is rediscovered. Operations are never dropped after N attempts. Ordering: a permanently failed operation does not block later independent ones; operations that depend on it (a collection on a failed invoice) are sent but flagged.

## 7. Download feed
- `change_log.seq` is a monotonic cursor, scoped per representative. NULL scope = everyone.
- `upsert` carries the current row; `remove` tells the device to drop it (unassigned customer, archived product). Rows referenced by local history are hidden, not deleted.
- First sync, or a cursor older than the log's retention, triggers a paged **snapshot** tagged with the `seq` it was taken at.
- `payload.location` (representative app 1.4.0 on): `latitude`, `longitude`, `accuracy` in metres, `at` in milliseconds, and `mock: true` when the system says another app made it up. It is inside the signed payload. The desktop accepts an operation without it, from an older app, and shows that it is missing.
- The snapshot also carries `prepared` (the trip's invoices made out at the office) and `paper` (the heading of receipts: `line`, `logo` as a base64 PNG, `warehouse`). A `sales_invoice` that delivers a prepared one names it in `preparedId` and keeps its number.
- Stock: the server sends representative movements. Before applying a new stock snapshot the server must have received all of the device's pending operations (guaranteed by upload-first); otherwise the device would double count.

## 8. Restore safety (server epoch)
If the desktop restores an older backup, it has lost operations the phones believe were received.
- Every restore generates a new `serverEpoch`.
- Phones keep received operations and attachments for at least 30 days after their settlement is approved.
- On an epoch change a phone re-sends everything it retains (same `opId`s, so nothing duplicates) and takes a fresh snapshot.
- The restore screen warns that desktop-only work done after the backup cannot be recovered this way.

## 9. Attachments
Images are compressed on the device (long edge 1600 px). 256 KB chunks: `PUT /sync/attachments/{id}` with offset; `HEAD` returns bytes already stored; the SHA-256 is checked on completion. A device keeps the file until the server confirms the full hash. Operations can be reviewed with attachments missing; the approver is warned.

## 10. Time
The desktop stamps `received_at` and `posted_at`. Business ordering uses these and `deviceSeq`, never the phone's clock. A phone clock differing by more than 10 minutes is reported as a warning.

## 11. Concurrency
The server runs all writes through one database writer queue. Several phones may upload at once; each batch is one transaction.

## 12. Test matrix (Phase 6)
Connection cut before/after server commit; repeated batch; same `opId` with altered payload; replayed session nonce; app killed mid-transaction; five devices uploading together; restore then resync; revoked and suspended device; attachment resumed after restart; `deviceSeq` gap.
