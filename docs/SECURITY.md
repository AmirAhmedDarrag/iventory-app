# Security

**Status: design draft (Phase 1). None of these controls exist yet.**

## 1. Threats considered
| Threat | Main control |
|---|---|
| Stranger on the warehouse Wi-Fi | TLS with pinned certificate; paired devices only; no unauthenticated business routes |
| Fake desktop server | Certificate fingerprint received through the pairing QR |
| Lost or stolen phone | Encrypted database, app lock, short sessions, device revocation |
| Representative manipulates data | Desktop revalidates everything; signed immutable operations; settlement reconciliation |
| Replay or duplicate upload | Single-use nonces; idempotent `opId`; unique `(device, deviceSeq)` |
| Office user abuses access | Roles, append-only ledgers, hash-chained audit log |
| Stolen desktop or backup drive | Database and backup encryption |
| Licence forgery | Ed25519 signatures; no signing code in the desktop |

**Not defended:** an administrator with full control of the desktop can ultimately alter it (the audit hash chain makes casual edits detectable, not impossible). Offline licensing limits are in [LICENSING.md](LICENSING.md).

## 2. Accounts and permissions
- Passwords: Argon2id, per-user salt, parameters tuned on target hardware (start: 64 MiB, 3 iterations).
- Lockout with growing delay after 5 failures.
- Permissions are checked in the application/domain layer, not only by hiding buttons.
- Default roles: Owner, Manager, Accountant, Storekeeper, Representative. Representatives cannot sign in to the desktop.
- First run forces creation of the owner account; there are no default credentials.

## 3. Transport
- The desktop generates its own key and certificate on first run.
- Pairing QR: address, port, certificate SHA-256 public-key fingerprint, one-time token (5 minutes).
- Phones pin that fingerprint, so changing IP addresses is fine and public certificate authorities are not needed.
- Manual pairing: enter the address and code, then compare a short fingerprint shown on both screens before continuing.
- Certificate renewal is announced to paired phones over the old trusted channel.

## 4. Server
Binds to the chosen LAN interface; per-route authorization; schema validation; body limits; rate limits on pairing, auth and uploads; parameterized SQL only; errors without internals; security events logged.

## 5. Data at rest
- Desktop and phone databases use SQLite3 Multiple Ciphers (through the `sqlite3` package build hook). The random key is kept in Windows DPAPI / Keychain / Keystore.
- Attachments live in the app's private directory; file encryption for them is a Phase 2 decision.
- **Backups** are encrypted with a **recovery passphrase** chosen at setup, not with the machine's key, so they can be restored on a replacement computer. If the passphrase is lost the backups cannot be opened; the setup screen says so and requires confirmation.
- Android auto-backup is disabled for both phone apps.

## 6. Devices
`pending → active → suspended | revoked`. Revoked: all requests refused. Suspended: may upload (held for review) but downloads nothing — the right choice for a representative leaving with unsynced sales. Revocation takes effect on the phone at its next contact; a lost phone's unsent work is reconciled at settlement.

## 7. Secrets in the repository
No keys, passwords or signing material in Git. Android/iOS signing files and test licence keys are git-ignored.

## 8. Required security tests
Unauthorized device · bad credentials · altered payload · duplicate and replay · unauthorized discount · negative stock · invalid licence signature · edited expiry · fingerprint mismatch · backup opened without passphrase · corrupt database · malformed and oversized requests · certificate mismatch.
