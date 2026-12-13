# Licensing

**Status: design draft (Phase 1). Not implemented.**
Licensing protects the product owner. It is completely separate from the warehouse's users and roles.

## 1. What offline licensing can and cannot do
- It **can** make a licence impossible to forge or edit, and tie it to one computer.
- It **cannot** remotely revoke anything. A customer who does not import a revocation file keeps working until the expiry date. **A lifetime licence cannot effectively be revoked.** For customers who may stop paying, sell time-limited licences.
- It **cannot** stop someone who controls the computer and patches the program. Clock-rollback detection and binding raise the effort; they are not guarantees.

## 2. Components
- `packages/license_format` — data types and **verification only**. Used by desktop and admin app.
- Signing code lives **only** inside `apps/license_admin`. The desktop build does not contain it.
- The desktop embeds a list of public keys, each with a `keyId`, so keys can be rotated.

## 3. Activation request (desktop → owner)
Contents: format version, product id, `installId`, install public key, hashed hardware components, business name, app version, platform, nonce, time. Signed with the install key, which proves the request was not altered in transit (not that the sender is honest). Delivered as a QR code or a `.wdsreq` file.

## 4. Licence file (owner → desktop)
```
"KZTL1" . base64url(payload bytes) . base64url(Ed25519 signature over "KZTL1." + base64url(payload))
```
The signature covers the exact bytes, so no JSON canonicalization is needed.

Payload: `formatVersion, keyId, licenseId, sequence, productId, customerId, customerName, licenseType, issuedAt, startsAt, expiresAt (null = lifetime), maxRepDevices, features[], installId, fingerprint{hashes}, minAppVersion?`.

`sequence` increases with every reissue. The desktop refuses a file whose sequence is not higher than the installed one for the same licence, so an old file cannot undo a change.

A **revocation** is a signed record (`licenseId`, `sequence`, `revokedAt`, reason) imported the same way.

## 5. Desktop validation
In order: format → known `keyId` → signature → product → install id → fingerprint match → sequence → dates → features and limits. The result is re-evaluated at startup and every hour, not cached as a boolean in the database.

## 6. Device binding
Components, each stored as `SHA-256(productSalt ‖ value)`:

| Windows | macOS |
|---|---|
| Machine GUID | Hardware UUID (IOPlatformUUID) |
| SMBIOS system UUID | Serial number |
| System volume serial | Boot volume UUID |

A match of **2 of 3** is valid, so one replaced part does not lock the customer out. MAC addresses are not used. Replacing the computer: customer sends a new request; owner issues a transfer (new sequence) and records the old device as retired. The old computer cannot be disabled remotely.

The sandboxed macOS app may not be able to read all of these; this needs a spike in Phase 2 before the list is final. Distribution outside the Mac App Store (notarized) is assumed.

## 7. Clock rollback
The desktop keeps a `lastTrustedTime` = the highest of: previous value, current clock, licence `issuedAt`, newest ledger and audit timestamps. It is stored encrypted in both the database and the OS secure store. If the clock is more than 48 h behind it, the app shows a warning and treats the licence as of `lastTrustedTime`. A customer whose clock was wrongly set in the future can be fixed with a newly issued licence (its `issuedAt` resets the mark).

## 8. Expiry policy
| State | Behaviour |
|---|---|
| Valid | everything |
| ≤14 days left | reminder banner |
| Grace, 7 days after expiry **[DECIDE]** | everything, prominent warning |
| Expired / revoked | view, search, reports, export, backup, restore, licence import work. New documents, postings, trips and pairing are blocked. Field uploads are still accepted and held for review, so work already done is not stranded **[DECIDE]** |

No data is ever deleted or encrypted away because of licence state.

## 9. License Administration app
- Separate Flutter app (Android, iOS), its own bundle id, its own database ([schema](schema/license_admin.sql)).
- Login: password (Argon2id) plus optional biometrics; auto-lock; OS backup of app data disabled; screenshots blocked on Android.
- Customers, search, history; new, renew, extend, revoke, reissue, transfer, change device count and features; trial, monthly, quarterly, annual, custom, lifetime.
- Flow: scan/import request → verify its signature → match or create customer → choose terms → re-enter passphrase → sign → export QR or file. Every step is audit-logged with a hash chain.

## 10. Signing key protection and recovery
Phone secure hardware does not provide a portable, non-exportable Ed25519 key on all supported devices, so:
- The 32-byte seed is generated on the phone and stored encrypted (AES-256-GCM) with a key derived from a **signing passphrase** (Argon2id); the ciphertext sits in Keychain/Keystore-backed storage.
- The seed is decrypted in memory only while signing, then overwritten as far as Dart allows. It is never logged or exported in clear.
- Trade-off: a compromised or rooted phone could capture the key while it is in use. Use a dedicated, updated phone.
- **Backup is mandatory at key creation**: an encrypted key file (passphrase) kept in two offline places, plus an encrypted export of the licence database. Losing the key means no more licences for installed customers without shipping a desktop update with a new public key. Leaking it means anyone can issue licences; recovery is a new key in a desktop update and reissuing every licence.
- Development builds use a separate test key that release desktops do not trust.
