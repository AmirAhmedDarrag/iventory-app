# Local API (v1)

**Status: pairing, sign-in, `hello` (Phase 2), `snapshot` (Phase 5), `operations` and `attachments` (Phase 6) are implemented. The change feed, `ack` and `/files` are design only.**

- Base URL: `https://<desktop-ip>:<port>/api/v1` (default port 8743, configurable).
- Served only while the desktop app is running.
- JSON bodies, at most 16 KB on the implemented routes. Non-sync routes are rate limited.
- Errors: `{"error":{"code":"...","message":"..."}}`.

## Endpoints

| Method and path | Auth | Purpose |
|---|---|---|
| `POST /pair` | one-time pairing token and signature by the new key | Register a device public key; status starts `pending` until the admin confirms |
| `POST /pair/office` | one-time token of an office user and signature by the new key | The same for the phone of an office user. Each of the two routes refuses the other's codes |
| `GET /pair/{deviceId}` | pairing token | Poll for confirmation |
| `GET /auth/nonce?deviceId=` | none (rate limited) | Single-use challenge |
| `POST /auth/session` | device signature over nonce + user password | Returns a 30-minute token |
| `DELETE /auth/session` | token | Logout |
| `GET /sync/hello` | token | Representative, device code, epoch, server time |
| `GET /sync/snapshot` | token, active device | Terms, products, prices, assigned and trip customers, balances, current trip, the representative's stock and movements |
| `GET /sync/copy?have=` | token, active device of an office user | A copy of what this user may see, as gzipped JSON. `x-copy-mark` names it, `x-copy-time` says when it was read. 304 when `have` names the same copy |
| `POST /sync/entries` | token, active device of an office user | Up to 20 signed entries, in the body and form of `/sync/operations` with the user's id in place of the representative's. Each answers `accepted`, `held` until somebody approves it, `refused` with a code (`record.*`, `conflict.*` naming the fields two people changed, `rejected` with the `reason` that was written, `withdrawn`, `denied`, `missing`, `malformed`, `version`, `tampered`, `bad_signature`, `hash_mismatch`, `internal`), or `later` when the desktop's licence does not run; those after a `later` are not answered |
| `POST /sync/entries/standing` | token, active device of an office user | `{"opIds": [...]}`, up to 200 of the entries this phone sent. Answers how each stands now, in the form above; one the desktop does not have is left out |
| `POST /sync/operations` | token, active or suspended | Up to 100 signed operations; one result each |
| `GET /sync/attachments/{id}` | token, declaring device | Bytes stored and whether complete |
| `PUT /sync/attachments/{id}?offset=` | token, declaring device | One chunk of at most 256 KB |
| `POST /sync/operations` | token | Upload an operation batch |
| `GET /sync/operations/status` | token | Review states and reasons |
| `GET /sync/changes?cursor=&limit=` | token | Change feed |
| `GET /sync/snapshot?page=` | token | Full reference data for this representative |
| `HEAD/PUT /sync/attachments/{id}` | token | Resumable attachment upload |
| `GET /files/{id}` | token | Product images in the representative's scope |
| `POST /sync/ack` | token | Cursor and pending count |

The other `/sync` routes are for representatives' phones and refuse an office user's, and the reverse.

There are no endpoints for administration, and no endpoint exposes the database file.

## Error codes
`invalid_request` 400 · `unauthenticated` 401 · `device_not_authorized` 403 · `forbidden` 403 · `not_found` 404 · `conflict` 409 · `payload_too_large` 413 · `unsupported_version` 426 · `rate_limited` 429 · `license_restricted` 403 · `internal` 500 (no stack traces or SQL in responses).

## Versioning
The path version changes only for breaking changes; `hello` carries the protocol number. Planned with sync: the desktop accepts the current and previous operation schema so phones can be updated after the desktop.
