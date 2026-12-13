-- License Administration app database. DESIGN DRAFT, Phase 1.
-- Private signing keys are NEVER stored here (see docs/LICENSING.md).
PRAGMA foreign_keys = ON;

CREATE TABLE license_admin_users (
  id TEXT PRIMARY KEY, display_name TEXT NOT NULL, password_hash TEXT NOT NULL,
  failed_attempts INTEGER NOT NULL DEFAULT 0, locked_until INTEGER, created_at INTEGER NOT NULL
) STRICT;
CREATE TABLE license_customers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, business_name TEXT, contact_person TEXT, phone TEXT, email TEXT,
  address TEXT, notes TEXT, status TEXT NOT NULL CHECK (status IN ('prospect','active','suspended','closed')),
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE license_activation_requests (
  id TEXT PRIMARY KEY, customer_id TEXT REFERENCES license_customers(id), install_id TEXT NOT NULL,
  install_public_key BLOB NOT NULL, raw BLOB NOT NULL, app_version TEXT NOT NULL, platform TEXT NOT NULL,
  requested_at INTEGER NOT NULL, imported_at INTEGER NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('new','used','rejected'))
) STRICT;
CREATE TABLE license_devices (
  id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES license_customers(id),
  install_id TEXT NOT NULL, fingerprint_json TEXT NOT NULL, label TEXT,
  first_seen_at INTEGER NOT NULL, retired_at INTEGER
) STRICT;
CREATE TABLE license_signing_metadata (
  key_id TEXT PRIMARY KEY, public_key BLOB NOT NULL, created_at INTEGER NOT NULL,
  retired_at INTEGER, last_backup_at INTEGER
) STRICT;
CREATE TABLE license_records (
  license_id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES license_customers(id),
  product_id TEXT NOT NULL, device_id TEXT NOT NULL REFERENCES license_devices(id),
  license_type TEXT NOT NULL CHECK (license_type IN ('trial','monthly','quarterly','annual','custom','lifetime')),
  starts_at INTEGER NOT NULL, expires_at INTEGER, max_rep_devices INTEGER NOT NULL CHECK (max_rep_devices >= 0),
  features_json TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('active','superseded','expired','revoked')),
  sequence INTEGER NOT NULL, format_version INTEGER NOT NULL,
  CHECK ((license_type = 'lifetime') = (expires_at IS NULL))
) STRICT;
CREATE TABLE license_issuance_history (
  id TEXT PRIMARY KEY, license_id TEXT NOT NULL REFERENCES license_records(license_id),
  sequence INTEGER NOT NULL, key_id TEXT NOT NULL REFERENCES license_signing_metadata(key_id),
  payload BLOB NOT NULL, signature BLOB NOT NULL,
  reason TEXT NOT NULL CHECK (reason IN ('new','renewal','reissue','device_transfer','modification')),
  issued_by TEXT NOT NULL REFERENCES license_admin_users(id), issued_at INTEGER NOT NULL,
  UNIQUE (license_id, sequence)
) STRICT;
CREATE TABLE license_renewal_history (
  id TEXT PRIMARY KEY, license_id TEXT NOT NULL REFERENCES license_records(license_id),
  previous_expires_at INTEGER, new_expires_at INTEGER, renewed_at INTEGER NOT NULL, note TEXT
) STRICT;
CREATE TABLE license_revocation_history (
  id TEXT PRIMARY KEY, license_id TEXT NOT NULL REFERENCES license_records(license_id),
  reason TEXT NOT NULL, payload BLOB NOT NULL, signature BLOB NOT NULL, revoked_at INTEGER NOT NULL
) STRICT;
CREATE TABLE license_audit_logs (
  seq INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, admin_id TEXT, action TEXT NOT NULL,
  entity_id TEXT, detail_json TEXT, prev_hash TEXT NOT NULL, hash TEXT NOT NULL UNIQUE
) STRICT;
CREATE TRIGGER trg_lal_no_update BEFORE UPDATE ON license_audit_logs BEGIN SELECT RAISE(ABORT, 'audit_is_append_only'); END;
CREATE TRIGGER trg_lal_no_delete BEFORE DELETE ON license_audit_logs BEGIN SELECT RAISE(ABORT, 'audit_is_append_only'); END;
