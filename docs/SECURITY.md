# Security

**Status: accounts, transport, server, encryption at rest and device states are implemented (Phase 2). Not implemented: phone app lock, attachment encryption, operation signing, sync-time checks.**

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
- Passwords: Argon2id, per-user salt. Desktop: 64 MiB, 3 iterations; phone offline verifier: 19 MiB, 2 iterations. Not yet timed on real phones or Windows.
- The account locks for a while after 5 failures.
- Permissions are checked in the application/domain layer, not only by hiding buttons.
- Default roles: Owner, Manager, Accountant, Storekeeper, Seller, Representative. Representatives cannot sign in to the desktop.
- The owner chooses each office user's permissions (`users.permissions`; empty means the role's). `Repository.change` and `Reports.run` refuse what is not held. Plain reading is held back by the screens, not by the data layer. Managing users and settings cannot be given to anyone else.
- The session is kept in memory only: the program asks for a username and password each time it opens.
- Each office user signs in from the computer, the phone, or both (`users.signs_in_from`). The computer refuses those meant for the phone alone, and the server those meant for the computer alone.
- A forgotten owner sign-in is recovered only by a signed, single-use answer from the product owner, bound to the computer ([Licensing §12](LICENSING.md)).
- First run forces creation of the owner account; there are no default credentials.

## 3. Transport
- The desktop generates its own key and certificate on first run.
- Pairing QR: address, port, SHA-256 fingerprint of the certificate, one-time token (5 minutes).
- Phones pin that fingerprint, so changing IP addresses is fine and public certificate authorities are not needed.
- Manual pairing: enter the address and code, then compare a short fingerprint shown on both screens before continuing.
- Certificate renewal over the old trusted channel is not implemented.

## 4. Server
Binds to the chosen LAN interface; per-route authorization; schema validation; body limits; rate limits on pairing, auth and uploads; parameterized SQL only; errors without internals; security events logged.

## 5. Data at rest
- Desktop and phone databases use SQLite3 Multiple Ciphers (through the `sqlite3` package build hook). The random key is kept in Windows DPAPI / Keychain / Keystore. On macOS the login keychain is used, not the data-protection keychain.
- Attachments live in the app's private directory; file encryption for them is a Phase 2 decision.
- What an office user enters on a phone is signed by its key. The desktop checks the signature, and what the user may do now, for each entry; a copy altered on the phone gains nothing. Refused signatures are written to the audit log.
- What an administrator has chosen to approve first is not carried out until then. The approval is recorded with who gave it, and the entry under who entered it. Nobody without the permission to approve can carry out a held entry, and taking one back is for its own user alone.
- An office user's phone holds an encrypted copy of what they may see. It has no passwords of anyone; its own user's offline verifier is in the phone's secure storage.
- **Backups** are encrypted with a **recovery passphrase** chosen at setup, not with the machine's key, so they can be restored on a replacement computer. If the passphrase is lost the backups cannot be opened; the setup screen says so and requires confirmation. The passphrase is also kept in the desktop's secure storage so automatic backups can run.
- Android auto-backup is disabled for both phone apps.

## 6. Devices
`pending → active → suspended | revoked`. Revoked: all requests refused. Suspended: may upload (held for review) but downloads nothing — the right choice for a representative leaving with unsynced sales. Revocation takes effect on the phone at its next contact; a lost phone's unsent work is reconciled at settlement.

An office user's phone: revoking it, or stopping its user, erases the copy, and whatever it had not sent, at its next contact; suspending it signs the user out and keeps the copy closed until the phone is active again. A phone that never comes back to the network keeps its encrypted copy, and whoever knows the last password can open it there. These phones do not count against the licence's number of phones.

## 7. Secrets in the repository
No keys, passwords or signing material in Git. Android/iOS signing files and test licence keys are git-ignored.

## 8. Required security tests
Unauthorized device · bad credentials · altered payload · duplicate and replay · unauthorized discount · negative stock · invalid licence signature · edited expiry · fingerprint mismatch · backup opened without passphrase · corrupt database · malformed and oversized requests · certificate mismatch.
