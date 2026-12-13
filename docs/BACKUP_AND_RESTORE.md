# Backup and Restore

**Status: partly implemented (Phase 2).** Working: an encrypted, verified copy of the database (manual, daily at start-up, before a migration), and restore in code. Not yet: attachments, images and manifest in the archive, restore screen, missing-drive warning and fallback. The rest of this page is the target design.

## What a backup contains
One encrypted archive: a consistent database copy made with SQLite's online backup API (or `VACUUM INTO`), attachments and product images, and a manifest (schema version, app version, hashes, time). A live database file is never copied directly.

## When
Daily (first run of the day and on exit), manual, before migrations and updates, and before every restore. Default retention: 30 daily, 12 monthly **[DECIDE]**.

## Where
A configurable folder, including an external or USB drive. A missing drive raises a visible warning, and the backup also falls back to the local folder. Backups kept only on the same disk do not protect against disk failure; the app warns about that.

## Verification
After writing: reopen, `PRAGMA integrity_check`, foreign key check, hash comparison. Results go to `backup_history`.

## Encryption
Recovery passphrase set at first run (see [SECURITY.md](SECURITY.md)). Without it a backup cannot be restored by anyone.

## Restore
1. Stop the local server.
2. Choose a file; enter the passphrase; verify it and show its date, versions and record counts.
3. Back up the current database.
4. Restore to a temporary location, verify, migrate if older, then swap atomically.
5. Generate a new server epoch so phones re-send retained operations ([SYNC_PROTOCOL.md](SYNC_PROTOCOL.md) §8).
6. Write an audit entry.

A restore never brings back an old licence state: the newest licence sequence wins.
