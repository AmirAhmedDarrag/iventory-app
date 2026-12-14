# Licensing

**Status: implemented (Phase 8); activation changed on 2026-12-14** at the owner's request to work like their clinic application: a short device code instead of a signed request, and the application stays shut without a running licence.
Licensing protects the product owner. It is completely separate from the warehouse's users and roles.

## 1. What offline licensing can and cannot do
- It **can** make a licence impossible to forge or edit, and tie it to one computer.
- It **cannot** remotely revoke anything. A customer who does not import a revocation file keeps working until the expiry date. **A lifetime licence cannot effectively be revoked.** For customers who may stop paying, sell time-limited licences.
- It **cannot** stop someone who controls the computer and patches the program. Clock-rollback detection and binding raise the effort; they are not guarantees.

## 2. Components
- `packages/license_format` — data types and **verification only**. Used by desktop and admin app.
- Signing code lives **only** inside `apps/license_admin`. The desktop build does not contain it.
- The desktop embeds a list of public keys, each with a `keyId`, so keys can be rotated.

## 3. Activation
1. The desktop opens on «تفعيل البرنامج» and nothing else, before the first owner account is made. It shows the computer's **device code**, as text and QR.
2. The customer sends the code. In the License Administration app the owner picks the customer, scans or pastes the code, chooses the terms and signs.
3. The customer imports the `.kzlic` file or pastes the code starting `KZTL1`. The application opens, and from then on starts directly, offline.

The device code is the 32-byte fingerprint of §6 and a 2-byte checksum in Crockford Base32, in groups of five. A typing mistake is refused; case, spaces and dashes do not matter. It is not secret and proves nothing about the sender.

## 4. Licence file (owner → desktop)
```
"KZTL1" . base64url(payload bytes) . base64url(Ed25519 signature over "KZTL1." + base64url(payload))
```
The signature covers the exact bytes, so no JSON canonicalization is needed.

Payload (`formatVersion` 2): `formatVersion, keyId, licenseId, sequence, productId, customerId, customerName, licenseType, issuedAt, startsAt, expiresAt (null = lifetime), maxRepDevices, features[], device`, plus `kind` (`license` or `revocation`).

`sequence` increases with every reissue. The desktop refuses a file older than the installed one for the same licence, so an old file cannot undo a change. The same file may be imported again, for example after reinstalling. A file that has already ended is refused.

A **revocation** is a signed record (`licenseId`, `sequence`, `revokedAt`, reason) imported the same way.

## 5. Desktop validation
In order: format → known `keyId` → signature → product → device → sequence → dates → limits. The result is re-evaluated at startup and every hour, not cached as a boolean in the database.

## 6. Device binding
One fingerprint: `SHA-256("khazanti-device-fingerprint/v1\n" + "key=value\n"…)` over the usable identifiers, sorted. Serial numbers never leave the computer.

| | Identifiers |
|---|---|
| Windows | SMBIOS system UUID, system serial, board serial, processor id (read with Win32 calls); `MachineGuid` only if the board has no usable serials |
| macOS | hardware UUID, serial number |

Placeholders such as "To be filled by O.E.M." are ignored.

| Event | What the customer does |
|---|---|
| Update or reinstall of the application | nothing |
| Windows or macOS reinstalled, same computer | imports the same file again |
| Disk, memory, graphics or network replaced | nothing |
| Main board or processor replaced, or a new computer | sends the new device code; the owner transfers the licence |

A backup restored on another computer does not carry the activation. The old computer cannot be disabled remotely. The Windows reading comes from the clinic application, where CI runs it on Windows; it has never run inside this one.

## 7. Clock rollback
The desktop keeps a trusted time: the highest of the previous value, the current clock and the audit entries written since the last imported licence. It is stored in the encrypted database and in the OS secure store, and every check uses it instead of the clock. If the clock is more than 48 h behind it, a warning is shown. Importing a newly issued licence resets it, which repairs a clock that was once set into the future.

## 8. Expiry policy
| State | Behaviour |
|---|---|
| Valid | everything |
| 14 days left or fewer | reminder bar |
| Not activated, ended, revoked, not started, other computer | **only the activation page opens** |

There is no grace period. The check runs at startup, every hour and after each import; when a licence ends while the application is open, its pages and dialogs close.

No data is deleted or encrypted away: everything returns with the next licence. While shut, the daily backup still runs at startup, and the local server still receives what phones send and holds it for review, so a late renewal loses no field work.

## 9. License Administration app
- Separate Flutter app (Android, iOS), its own bundle id and encrypted database ([schema](schema/license_admin.sql)).
- Sign-in with a password (Argon2id), growing lock-out after five failures, locks after a minute out of sight. OS backup is disabled on Android; screenshots are blocked on Android.
- Customers with search; new, renew, modify, transfer and revoke; trial (14 days), monthly, quarterly, annual, custom, lifetime; device count. Every signed file is kept and can be sent again.
- Flow: scan or paste the device code → its checksum is checked → choose terms → enter the signing passphrase → sign → QR, copy or share. Actions are audit-logged with a hash chain.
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

The admin app shows this value after the key is created. It is public. For releases put it in `ownerLicenseKeys` (`apps/desktop/lib/src/fingerprint.dart`), so every build has it; the option above is for trials. Without a key the build cannot be activated. Use a throwaway key for development builds and never give a release build two keys.

- No licensed modules are defined yet; `features` is carried but empty.
- The admin app is in Arabic only, and has no biometric unlock.
- The admin app database may be included in iOS device backups; it is encrypted with a key that does not leave the phone, so move phones with the app's own backup.
- Restoring an older database does not undo a newer licence or revocation on the same computer: the latest files are kept in the secure store and applied again. Wiping that store as well would.
- The admin backup holds the signing key and all records under the signing passphrase. It can be restored only into an empty installation.
- Licences issued before 2026-12-14 (format 1) are not accepted. The admin app keeps their records; give them a device code with «نقل لجهاز».

## 12. Recovering the owner's sign-in
1. On the desktop's sign-in page the owner opens «نسيت اسم المستخدم أو كلمة المرور؟». It shows a recovery code: the computer's fingerprint, a random 8-byte number and a checksum, as text and QR.
2. License Administration (key-with-arrow button on the customers page) reads the code and names the customer whose licence it issued for that computer. **Call them on their recorded number before signing: whoever uses the answer signs in as the owner.**
3. Signing gives `{kind: password_reset, productId, device, request, issuedAt, keyId}` in the licence file format. It holds no password.
4. The desktop checks the signature, the computer and the number, shows the owner's username and takes a new password.

The number is kept in the system's secure store for seven days and cleared when used, so an answer works once, and restoring an older backup does not bring it back. Both applications must be 1.2.0 or later. Consequence: the signing key can now also open a customer's desktop, though only together with a code shown on that computer.
