# Backup and Restore

**Status: implemented (Phase 9).** Not yet done: a retention limit, a backup on exit, and a drill on a second physical computer.

## What a backup contains
One encrypted file (`.kzbackup`): a consistent copy of the database made with `VACUUM INTO`, the photos received from phones, and the time it was made. A live database file is never copied directly. The photos are stored inside the encrypted copy, so one passphrase protects everything.

## When
Automatically when the application opens, if the last one is older than 20 hours; manually; before a restore; and before a file of Excel data is entered. Before a database upgrade, a plain copy of the still encrypted database goes to `backups/` in the data folder. Nothing is deleted automatically, so the folder grows **[DECIDE retention]**.

## Where
A configurable folder, including an external or USB drive. If the folder is missing, the backup is written beside the data instead and the application says so. A backup kept only on the same disk does not protect against disk failure. The bell warns when there has been no backup for 48 hours.

## Verification
After writing: the file is reopened with the passphrase, then `PRAGMA integrity_check` and the foreign key check. Results go to the backup history.

## Encryption
Recovery passphrase set at first run (see [SECURITY.md](SECURITY.md)). Without it a backup cannot be restored by anyone.

## Restore
Owner only, from the backup page; on a new computer, from the first screen.

1. Choose the file and enter the passphrase. The application shows when it was made and how many products, customers, invoices and photos it holds.
2. Confirm. The current data is backed up, the local server stops, and the file is put in place. The replaced database is also kept beside it.
3. A new server epoch is issued so phones send their retained operations again ([SYNC_PROTOCOL.md](SYNC_PROTOCOL.md) §8). Phones keep trusting the server, because its certificate is part of the data.
4. Sign in again.

On the same computer a restore does not bring back an older licence: the newest one is kept in the operating system's secure store and applied again. A new computer needs the licence transferred to it ([LICENSING.md](LICENSING.md)).
