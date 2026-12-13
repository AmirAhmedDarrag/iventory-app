-- Copy of apps/license_admin/lib/src/admin.drift, which is what runs.
-- License administration database, on the owner's phone only. The private
-- signing key is never stored here (docs/LICENSING.md §10).
CREATE TABLE admin_users (
  id TEXT NOT NULL PRIMARY KEY, display_name TEXT NOT NULL, password_hash TEXT NOT NULL,
  failed_attempts INTEGER NOT NULL DEFAULT 0, locked_until INTEGER, created_at INTEGER NOT NULL
) STRICT;
CREATE TABLE customers (
  id TEXT NOT NULL PRIMARY KEY, name TEXT NOT NULL, business_name TEXT, contact_person TEXT, phone TEXT,
  email TEXT, address TEXT, notes TEXT, status TEXT NOT NULL CHECK (status IN ('prospect','active','suspended','closed')),
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE activation_requests (
  id TEXT NOT NULL PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES customers(id), install_id TEXT NOT NULL,
  raw TEXT NOT NULL, business_name TEXT NOT NULL, app_version TEXT NOT NULL, platform TEXT NOT NULL,
  requested_at INTEGER NOT NULL, imported_at INTEGER NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('new','used'))
) STRICT;
CREATE TABLE licenses (
  license_id TEXT NOT NULL PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES customers(id),
  install_id TEXT NOT NULL, fingerprint_json TEXT NOT NULL, platform TEXT NOT NULL,
  license_type TEXT NOT NULL CHECK (license_type IN ('trial','monthly','quarterly','annual','custom','lifetime')),
  starts_at INTEGER NOT NULL, expires_at INTEGER, max_rep_devices INTEGER NOT NULL CHECK (max_rep_devices >= 0),
  features_json TEXT NOT NULL, status TEXT NOT NULL CHECK (status IN ('active','revoked')),
  sequence INTEGER NOT NULL,
  CHECK ((license_type = 'lifetime') = (expires_at IS NULL))
) STRICT;
-- Every file ever signed, so it can be sent again without signing again.
CREATE TABLE issuances (
  id TEXT NOT NULL PRIMARY KEY, license_id TEXT NOT NULL REFERENCES licenses(license_id),
  sequence INTEGER NOT NULL, key_id TEXT NOT NULL, file TEXT NOT NULL,
  reason TEXT NOT NULL CHECK (reason IN ('new','renewal','modification','device_transfer','revocation')),
  note TEXT, issued_by TEXT NOT NULL REFERENCES admin_users(id), issued_at INTEGER NOT NULL,
  UNIQUE (license_id, sequence)
) STRICT;
CREATE TABLE audit_logs (
  seq INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, admin_id TEXT, "action" TEXT NOT NULL,
  entity_id TEXT, detail_json TEXT, prev_hash TEXT NOT NULL, hash TEXT NOT NULL UNIQUE
) STRICT;
CREATE TRIGGER trg_audit_no_update BEFORE UPDATE ON audit_logs BEGIN SELECT RAISE(ABORT, 'audit_is_append_only'); END;
CREATE TRIGGER trg_audit_no_delete BEFORE DELETE ON audit_logs BEGIN SELECT RAISE(ABORT, 'audit_is_append_only'); END;
