-- Representative mobile database. DESIGN DRAFT, Phase 1.
-- Conventions as in desktop.sql. Reference tables are replaced by downloads;
-- operation tables are created on the device and never deleted before retention ends.
PRAGMA foreign_keys = ON;

CREATE TABLE local_user (
  user_id TEXT PRIMARY KEY, representative_id TEXT NOT NULL, username TEXT NOT NULL, display_name TEXT NOT NULL,
  offline_verifier TEXT NOT NULL, permissions_json TEXT NOT NULL,
  max_discount_bp INTEGER NOT NULL, may_override_price INTEGER NOT NULL, may_sell_on_credit INTEGER NOT NULL,
  server_checked_at INTEGER NOT NULL
) STRICT;
CREATE TABLE local_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL) STRICT;

---------------------------------------------------------------- Reference data (download)
CREATE TABLE local_categories (id TEXT PRIMARY KEY, parent_id TEXT, name_ar TEXT NOT NULL, name_en TEXT) STRICT;
CREATE TABLE local_units (id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT NOT NULL, symbol TEXT NOT NULL) STRICT;
CREATE TABLE local_products (
  id TEXT PRIMARY KEY, sku TEXT NOT NULL, name_ar TEXT NOT NULL, name_en TEXT, category_id TEXT,
  base_unit_id TEXT NOT NULL, tax_rate_bp INTEGER NOT NULL, tracks_batches INTEGER NOT NULL,
  status TEXT NOT NULL, image_path TEXT
) STRICT;
CREATE TABLE local_product_units (
  id TEXT PRIMARY KEY, product_id TEXT NOT NULL, unit_id TEXT NOT NULL, factor INTEGER NOT NULL CHECK (factor > 0),
  barcode TEXT, is_default_sale INTEGER NOT NULL
) STRICT;
CREATE INDEX ix_local_barcode ON local_product_units (barcode);
CREATE TABLE local_batches (id TEXT PRIMARY KEY, product_id TEXT NOT NULL, batch_no TEXT NOT NULL, expiry_date TEXT) STRICT;
CREATE TABLE local_prices (
  id TEXT PRIMARY KEY, product_unit_id TEXT NOT NULL, customer_id TEXT, kind TEXT NOT NULL,
  amount INTEGER NOT NULL, min_qty INTEGER NOT NULL DEFAULT 1, valid_from INTEGER NOT NULL, valid_to INTEGER
) STRICT;
CREATE TABLE local_promotions (id TEXT PRIMARY KEY, kind TEXT NOT NULL, rule_json TEXT NOT NULL, starts_at INTEGER NOT NULL, ends_at INTEGER) STRICT;
CREATE TABLE local_customers (
  id TEXT PRIMARY KEY, code TEXT, name TEXT NOT NULL, category TEXT, phone TEXT, address TEXT,
  latitude REAL, longitude REAL, credit_limit INTEGER NOT NULL, status TEXT NOT NULL
) STRICT;
CREATE TABLE local_customer_balances (customer_id TEXT PRIMARY KEY, posted_balance INTEGER NOT NULL, as_of INTEGER NOT NULL) STRICT;
CREATE TABLE local_customer_history (
  id TEXT PRIMARY KEY, customer_id TEXT NOT NULL, kind TEXT NOT NULL, number TEXT NOT NULL,
  amount INTEGER NOT NULL, occurred_at INTEGER NOT NULL, lines_json TEXT
) STRICT;
CREATE TABLE local_expense_categories (id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT) STRICT;
CREATE TABLE local_routes (id TEXT PRIMARY KEY, name TEXT NOT NULL) STRICT;
CREATE TABLE local_route_customers (route_id TEXT NOT NULL, customer_id TEXT NOT NULL, visit_order INTEGER NOT NULL, PRIMARY KEY (route_id, customer_id)) STRICT;
CREATE TABLE local_trips (
  id TEXT PRIMARY KEY, number TEXT NOT NULL, route_id TEXT, scheduled_date TEXT NOT NULL, status TEXT NOT NULL,
  customers_json TEXT NOT NULL
) STRICT;
CREATE TABLE local_dispatch_orders (
  id TEXT PRIMARY KEY, number TEXT NOT NULL, trip_id TEXT NOT NULL, status TEXT NOT NULL, items_json TEXT NOT NULL,
  confirmed_at INTEGER
) STRICT;

---------------------------------------------------------------- Stock held by this representative
CREATE TABLE local_inventory_movements (
  id TEXT PRIMARY KEY, type TEXT NOT NULL, product_id TEXT NOT NULL, batch_id TEXT NOT NULL,
  bucket TEXT NOT NULL CHECK (bucket IN ('sellable','damaged','expired','quarantine')),
  qty_delta INTEGER NOT NULL CHECK (qty_delta <> 0), source_type TEXT NOT NULL, source_id TEXT NOT NULL,
  origin TEXT NOT NULL CHECK (origin IN ('server','device')), occurred_at INTEGER NOT NULL
) STRICT;
CREATE TABLE local_stock (
  product_id TEXT NOT NULL, batch_id TEXT NOT NULL, bucket TEXT NOT NULL, qty INTEGER NOT NULL CHECK (qty >= 0),
  PRIMARY KEY (product_id, batch_id, bucket)
) STRICT;

---------------------------------------------------------------- Operations created on the device
CREATE TABLE local_invoices (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT NOT NULL UNIQUE, customer_id TEXT NOT NULL,
  trip_id TEXT, payment_terms TEXT NOT NULL, subtotal INTEGER NOT NULL, discount_total INTEGER NOT NULL,
  tax_total INTEGER NOT NULL, total INTEGER NOT NULL, paid INTEGER NOT NULL, issued_at INTEGER NOT NULL
) STRICT;
CREATE TABLE local_invoice_items (
  id TEXT PRIMARY KEY, invoice_id TEXT NOT NULL REFERENCES local_invoices(id), line_no INTEGER NOT NULL,
  product_id TEXT NOT NULL, batch_id TEXT NOT NULL, product_name_snapshot TEXT NOT NULL,
  unit_id TEXT NOT NULL, unit_factor INTEGER NOT NULL, unit_qty INTEGER NOT NULL, base_qty INTEGER NOT NULL,
  list_price INTEGER NOT NULL, unit_price INTEGER NOT NULL, price_source TEXT NOT NULL,
  discount INTEGER NOT NULL, tax_rate_bp INTEGER NOT NULL, tax INTEGER NOT NULL, line_total INTEGER NOT NULL,
  promotion_id TEXT, is_free INTEGER NOT NULL, UNIQUE (invoice_id, line_no)
) STRICT;
CREATE TABLE local_collections (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT NOT NULL UNIQUE, customer_id TEXT NOT NULL,
  invoice_id TEXT, amount INTEGER NOT NULL CHECK (amount > 0), method TEXT NOT NULL, bank_reference TEXT,
  collected_at INTEGER NOT NULL
) STRICT;
CREATE TABLE local_returns (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT NOT NULL UNIQUE, customer_id TEXT NOT NULL,
  invoice_ref TEXT, credit_total INTEGER NOT NULL, returned_at INTEGER NOT NULL
) STRICT;
CREATE TABLE local_return_items (
  id TEXT PRIMARY KEY, return_id TEXT NOT NULL REFERENCES local_returns(id), product_id TEXT NOT NULL,
  batch_id TEXT NOT NULL, base_qty INTEGER NOT NULL CHECK (base_qty > 0), credit INTEGER NOT NULL,
  reason TEXT NOT NULL, declared_condition TEXT NOT NULL
) STRICT;
CREATE TABLE local_expenses (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT NOT NULL UNIQUE, category_id TEXT NOT NULL,
  amount INTEGER NOT NULL CHECK (amount > 0), description TEXT, spent_at INTEGER NOT NULL
) STRICT;
CREATE TABLE local_visits (
  id TEXT PRIMARY KEY, op_id TEXT UNIQUE, customer_id TEXT NOT NULL, trip_id TEXT,
  checked_in_at INTEGER NOT NULL, checked_out_at INTEGER, latitude REAL, longitude REAL,
  outcome TEXT, reason TEXT, note TEXT
) STRICT;
CREATE TABLE local_settlements (
  id TEXT PRIMARY KEY, op_id TEXT NOT NULL UNIQUE, trip_id TEXT NOT NULL,
  expected_cash INTEGER NOT NULL, actual_cash INTEGER NOT NULL, items_json TEXT NOT NULL,
  note TEXT, submitted_at INTEGER NOT NULL
) STRICT;

---------------------------------------------------------------- Sync
-- Written in the same transaction as the business rows above.
CREATE TABLE sync_outbox (
  op_id TEXT PRIMARY KEY, device_seq INTEGER NOT NULL UNIQUE, type TEXT NOT NULL, schema_version INTEGER NOT NULL,
  trip_id TEXT, payload TEXT NOT NULL, payload_sha256 TEXT NOT NULL, signature BLOB NOT NULL,
  created_at INTEGER NOT NULL,
  transfer_state TEXT NOT NULL CHECK (transfer_state IN ('pending','uploading','received','failed')),
  review_state TEXT CHECK (review_state IN ('received','under_review','clarification','flagged','approved','rejected','conflict')),
  review_reason TEXT, retry_count INTEGER NOT NULL DEFAULT 0, next_attempt_at INTEGER,
  last_error TEXT, server_epoch TEXT, received_at INTEGER
) STRICT;
CREATE TABLE sync_inbox (
  server_epoch TEXT NOT NULL, change_seq INTEGER NOT NULL, entity TEXT NOT NULL, entity_id TEXT NOT NULL,
  action TEXT NOT NULL, data TEXT, applied_at INTEGER, PRIMARY KEY (server_epoch, change_seq)
) STRICT;
CREATE TABLE sync_history (
  id TEXT PRIMARY KEY, started_at INTEGER NOT NULL, finished_at INTEGER, uploaded INTEGER NOT NULL DEFAULT 0,
  downloaded INTEGER NOT NULL DEFAULT 0, error TEXT
) STRICT;
CREATE TABLE local_attachments (
  id TEXT PRIMARY KEY, op_id TEXT NOT NULL, kind TEXT NOT NULL, path TEXT NOT NULL, sha256 TEXT NOT NULL,
  size_bytes INTEGER NOT NULL, uploaded_bytes INTEGER NOT NULL DEFAULT 0,
  state TEXT NOT NULL CHECK (state IN ('pending','uploading','received','failed'))
) STRICT;
