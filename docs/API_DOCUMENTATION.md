# Local API (v1)

**Status: design draft (Phase 1). No server exists yet.** This contract will be replaced by documentation of the implemented endpoints in Phases 2 and 6.

- Base URL: `https://<desktop-ip>:<port>/api/v1` (default port 8743, configurable).
- Served only while the desktop app is running.
- JSON bodies; size limits per route; unknown fields rejected on writes.
- Every response carries `requestId`. Errors: `{"error":{"code":"...","message":"...","details":{}},"requestId":"..."}`.

## Endpoints

| Method and path | Auth | Purpose |
|---|---|---|
| `POST /pair` | one-time pairing token | Register a device public key; status starts `pending` until the admin confirms |
| `GET /pair/{deviceId}` | pairing token | Poll for confirmation |
| `GET /auth/nonce` | none (rate limited) | Single-use challenge |
| `POST /auth/session` | device signature over nonce + user password | Returns a 30-minute token |
| `DELETE /auth/session` | token | Logout |
| `GET /sync/hello` | token | Epoch, versions, server time, device status |
| `POST /sync/operations` | token | Upload an operation batch |
| `GET /sync/operations/status` | token | Review states and reasons |
| `GET /sync/changes?cursor=&limit=` | token | Change feed |
| `GET /sync/snapshot?page=` | token | Full reference data for this representative |
| `HEAD/PUT /sync/attachments/{id}` | token | Resumable attachment upload |
| `GET /files/{id}` | token | Product images in the representative's scope |
| `POST /sync/ack` | token | Cursor and pending count |

There are no endpoints for administration, and no endpoint exposes the database file.

## Error codes
`invalid_request` 400 · `unauthenticated` 401 · `device_not_authorized` 403 · `forbidden` 403 · `not_found` 404 · `conflict` 409 · `payload_too_large` 413 · `unsupported_version` 426 · `rate_limited` 429 · `license_restricted` 403 · `internal` 500 (no stack traces or SQL in responses).

## Versioning
The path version changes only for breaking changes. `hello` advertises supported operation `schemaVersion`s; the desktop accepts the current and previous one so phones can be updated after the desktop.
