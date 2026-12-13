# Licensing

**Status: implemented (Phase 8).** Differences from the Phase 1 design are listed in §11.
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
Contents: format version, product id, `installId`, install public key, hashed hardware components, business name, app version, platform, time. Signed with the install key, which proves the request was not altered in transit (not that the sender is honest). Delivered as a QR code, pasted text or a `.kzreq` file; it starts with `KZTR1`.

## 4. Licence file (owner → desktop)
```
"KZTL1" . base64url(payload bytes) . base64url(Ed25519 signature over "KZTL1." + base64url(payload))
```
The signature covers the exact bytes, so no JSON canonicalization is needed.

Payload: `formatVersion, keyId, licenseId, sequence, productId, customerId, customerName, licenseType, issuedAt, startsAt, expiresAt (null = lifetime), maxRepDevices, features[], installId, fingerprint{hashes}`, plus `kind` (`license` or `revocation`).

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

The macOS app is not sandboxed (distribution outside the Mac App Store, notarized), so it can read these. The Windows readings have never run on Windows.

## 7. Clock rollback
The desktop keeps a trusted time: the highest of the previous value, the current clock and the audit entries written since the last imported licence. It is stored in the encrypted database and in the OS secure store, and every check uses it instead of the clock. If the clock is more than 48 h behind it, a warning is shown. Importing a newly issued licence resets it, which repairs a clock that was once set into the future.

## 8. Expiry policy
| State | Behaviour |
|---|---|
| Valid | everything |
| ≤14 days left | reminder banner |
| Grace, 7 days after expiry | everything, prominent warning |
| Not activated / expired / revoked / other computer | view, search, reports, export, backup, restore, licence import work. New documents, postings, trips and pairing are blocked. Field uploads are still accepted and held for review, so work already done is not stranded |

No data is ever deleted or encrypted away because of licence state.

## 9. License Administration app
- Separate Flutter app (Android, iOS), its own bundle id and encrypted database ([schema](schema/license_admin.sql)).
- Sign-in with a password (Argon2id), growing lock-out after five failures, locks after a minute out of sight. OS backup is disabled on Android; screenshots are blocked on Android.
- Customers with search; new, renew, modify, transfer and revoke; trial (14 days), monthly, quarterly, annual, custom, lifetime; device count. Every signed file is kept and can be sent again.
- Flow: scan, paste or open the request → its signature is checked → choose terms → enter the signing passphrase → sign → QR, copy or share. Actions are audit-logged with a hash chain.
- Modifying or transferring keeps the end date already paid for unless the type or date is changed. Renewing adds a period to what is left.

## 10. Signing key protection and recovery
Phone secure hardware does not provide a portable, non-exportable Ed25519 key on all supported devices, so:
- The 32-byte seed is generated on the phone and stored encrypted (AES-256-GCM) with a key derived from a **signing passphrase** (Argon2id); the ciphertext sits in Keychain/Keystore-backed storage.
- The seed is decrypted in memory only while signing, then overwritten as far as Dart allows. It is never logged or exported in clear.
- Trade-off: a compromised or rooted phone could capture the key while it is in use. Use a dedicated, updated phone.
- **Backup is mandatory at key creation**: an encrypted key file (passphrase) kept in two offline places, plus an encrypted export of the licence database. Losing the key means no more licences for installed customers without shipping a desktop update with a new public key. Leaking it means anyone can issue licences; recovery is a new key in a desktop update and reissuing every licence.
- Development builds use a separate test key that release desktops do not trust.

## 11. Building, and limits of this implementation
The desktop trusts only the keys it was built with:

```bash
cd apps/desktop && flutter build macos --dart-define=LICENSE_KEYS=<keyId>:<publicKey>
```

The admin app shows this value after the key is created. It is public. Without it the build cannot be activated. Use a throwaway key for development builds and never give a release build two keys.

- No licensed modules are defined yet; `features` is carried but empty.
- The admin app is in Arabic only, and has no biometric unlock.
- The admin app database may be included in iOS device backups; it is encrypted with a key that does not leave the phone, so move phones with the app's own backup.
- Restoring an older database does not undo a newer licence or revocation on the same computer: the latest files are kept in the secure store and applied again. Wiping that store as well would.
- The admin backup holds the signing key and all records under the signing passphrase. It can be restored only into an empty installation.
