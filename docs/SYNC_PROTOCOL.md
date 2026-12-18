# Synchronization Protocol (v1)

**Status: implemented (Phase 6), with the differences below.**

- Download is one full response (`GET /sync/snapshot`). The change feed, cursor and `POST /sync/ack` of §3 and §7 are not built.
- Attachments: `GET /sync/attachments/{id}` returns the bytes stored (instead of `HEAD`).
- Operation types in use: `sales_invoice`, `collection`, `customer_return`, `expense`, `visit`, `customer_request`, `load_confirmation`.
- After a download the phone re-applies the stock movements the desktop has not recorded (unsent, or in conflict), so sold goods do not reappear.
- The device keeps the password in memory while signed in, to renew an expired session.
- Operations depending on a failed one are not specially flagged.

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
