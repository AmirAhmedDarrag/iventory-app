-- Desktop (central) database. DESIGN DRAFT, Phase 1. The Drift schema written in
-- Phase 2 becomes the implementation; this file is the reviewed starting point.
--
-- Conventions
--   id          TEXT   UUIDv7
--   *_at        INTEGER UTC epoch milliseconds
--   amounts     INTEGER piasters (1/100 of the currency unit)
--   *_cost_u    INTEGER micro-piasters (piaster * 10000) per base unit
--   quantities  INTEGER in the product's base unit
--   *_bp        INTEGER basis points (1400 = 14%)
PRAGMA foreign_keys = ON;

---------------------------------------------------------------- System
CREATE TABLE application_settings (
  key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE database_migrations (
  version INTEGER PRIMARY KEY, applied_at INTEGER NOT NULL, app_version TEXT NOT NULL
) STRICT;
CREATE TABLE app_versions (
  version TEXT PRIMARY KEY, first_run_at INTEGER NOT NULL
) STRICT;
CREATE TABLE backup_history (
  id TEXT PRIMARY KEY, created_at INTEGER NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('daily','manual','pre_migration','pre_update','pre_restore')),
  path TEXT NOT NULL, size_bytes INTEGER NOT NULL, sha256 TEXT NOT NULL,
  schema_version INTEGER NOT NULL, verified_at INTEGER,
  status TEXT NOT NULL CHECK (status IN ('ok','failed','missing'))
) STRICT;
CREATE TABLE document_sequences (
  name TEXT PRIMARY KEY, next_value INTEGER NOT NULL CHECK (next_value > 0)
) STRICT;

---------------------------------------------------------------- Identity
CREATE TABLE roles (
  id TEXT PRIMARY KEY, code TEXT NOT NULL UNIQUE, name_ar TEXT NOT NULL, name_en TEXT NOT NULL,
  is_system INTEGER NOT NULL DEFAULT 0 CHECK (is_system IN (0,1))
) STRICT;
CREATE TABLE permissions (code TEXT PRIMARY KEY, description TEXT NOT NULL) STRICT;
CREATE TABLE role_permissions (
  role_id TEXT NOT NULL REFERENCES roles(id), permission_code TEXT NOT NULL REFERENCES permissions(code),
  PRIMARY KEY (role_id, permission_code)
) STRICT;
CREATE TABLE users (
  id TEXT PRIMARY KEY, username TEXT NOT NULL UNIQUE COLLATE NOCASE, display_name TEXT NOT NULL,
  password_hash TEXT NOT NULL, role_id TEXT NOT NULL REFERENCES roles(id),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
  failed_logins INTEGER NOT NULL DEFAULT 0, locked_until INTEGER,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;

---------------------------------------------------------------- Catalog
CREATE TABLE categories (
  id TEXT PRIMARY KEY, parent_id TEXT REFERENCES categories(id),
  name_ar TEXT NOT NULL, name_en TEXT, archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE brands (
  id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT, archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE units (
  id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT NOT NULL,
  symbol TEXT NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE products (
  id TEXT PRIMARY KEY, sku TEXT NOT NULL UNIQUE, name_ar TEXT NOT NULL, name_en TEXT,
  category_id TEXT REFERENCES categories(id), brand_id TEXT REFERENCES brands(id),
  base_unit_id TEXT NOT NULL REFERENCES units(id), image_path TEXT,
  tax_rate_bp INTEGER NOT NULL DEFAULT 0 CHECK (tax_rate_bp >= 0),
  min_stock INTEGER NOT NULL DEFAULT 0 CHECK (min_stock >= 0),
  tracks_batches INTEGER NOT NULL DEFAULT 0 CHECK (tracks_batches IN (0,1)),
  tracks_expiry INTEGER NOT NULL DEFAULT 0 CHECK (tracks_expiry IN (0,1)),
  status TEXT NOT NULL CHECK (status IN ('active','inactive','archived')),
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
-- factor = how many base units one of this unit holds. The base unit has factor 1.
CREATE TABLE product_units (
  id TEXT PRIMARY KEY, product_id TEXT NOT NULL REFERENCES products(id),
  unit_id TEXT NOT NULL REFERENCES units(id), factor INTEGER NOT NULL CHECK (factor > 0),
  barcode TEXT UNIQUE, is_default_sale INTEGER NOT NULL DEFAULT 0 CHECK (is_default_sale IN (0,1)),
  archived_at INTEGER, updated_at INTEGER NOT NULL,
  UNIQUE (product_id, unit_id)
) STRICT;
CREATE TABLE product_prices (
  id TEXT PRIMARY KEY, product_unit_id TEXT NOT NULL REFERENCES product_units(id),
  kind TEXT NOT NULL CHECK (kind IN ('sale','purchase','min_sale')),
  amount INTEGER NOT NULL CHECK (amount >= 0), min_qty INTEGER NOT NULL DEFAULT 1 CHECK (min_qty > 0),
  valid_from INTEGER NOT NULL, valid_to INTEGER, created_by TEXT NOT NULL REFERENCES users(id),
  updated_at INTEGER NOT NULL
) STRICT;
-- Every product has at least one batch row; untracked products use a single default batch.
CREATE TABLE batches (
  id TEXT PRIMARY KEY, product_id TEXT NOT NULL REFERENCES products(id),
  batch_no TEXT NOT NULL, expiry_date TEXT, created_at INTEGER NOT NULL,
  UNIQUE (product_id, batch_no)
) STRICT;

---------------------------------------------------------------- Parties
CREATE TABLE warehouses (
  id TEXT PRIMARY KEY, code TEXT NOT NULL UNIQUE, name TEXT NOT NULL, address TEXT,
  archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE warehouse_locations (
  id TEXT PRIMARY KEY, warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
  code TEXT NOT NULL, name TEXT, UNIQUE (warehouse_id, code)
) STRICT;
CREATE TABLE suppliers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT, archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE representatives (
  id TEXT PRIMARY KEY, code TEXT NOT NULL UNIQUE, user_id TEXT NOT NULL UNIQUE REFERENCES users(id),
  phone TEXT, warehouse_id TEXT REFERENCES warehouses(id),
  max_discount_bp INTEGER NOT NULL DEFAULT 0 CHECK (max_discount_bp BETWEEN 0 AND 10000),
  may_override_price INTEGER NOT NULL DEFAULT 0 CHECK (may_override_price IN (0,1)),
  may_sell_on_credit INTEGER NOT NULL DEFAULT 0 CHECK (may_sell_on_credit IN (0,1)),
  sales_target INTEGER, collection_target INTEGER,
  archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE registered_devices (
  id TEXT PRIMARY KEY, device_code TEXT NOT NULL UNIQUE, public_key BLOB NOT NULL,
  platform TEXT NOT NULL CHECK (platform IN ('android','ios')), name TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending','active','suspended','revoked')),
  paired_at INTEGER NOT NULL, revoked_at INTEGER,
  last_seen_at INTEGER, last_sync_at INTEGER, last_device_seq INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE TABLE user_devices (
  user_id TEXT NOT NULL REFERENCES users(id), device_id TEXT NOT NULL REFERENCES registered_devices(id),
  assigned_at INTEGER NOT NULL, unassigned_at INTEGER,
  PRIMARY KEY (user_id, device_id, assigned_at)
) STRICT;

---------------------------------------------------------------- Customers
CREATE TABLE customers (
  id TEXT PRIMARY KEY, code TEXT NOT NULL UNIQUE, name TEXT NOT NULL, category TEXT,
  phone TEXT, phone2 TEXT, representative_id TEXT REFERENCES representatives(id),
  credit_limit INTEGER NOT NULL DEFAULT 0 CHECK (credit_limit >= 0),
  status TEXT NOT NULL CHECK (status IN ('pending_approval','active','blocked','archived')),
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE customer_addresses (
  id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES customers(id),
  address TEXT NOT NULL, latitude REAL, longitude REAL,
  is_primary INTEGER NOT NULL DEFAULT 0 CHECK (is_primary IN (0,1))
) STRICT;
CREATE TABLE customer_prices (
  id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES customers(id),
  product_unit_id TEXT NOT NULL REFERENCES product_units(id),
  amount INTEGER NOT NULL CHECK (amount >= 0), valid_from INTEGER NOT NULL, valid_to INTEGER,
  updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE customer_notes (
  id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES customers(id),
  body TEXT NOT NULL, author_user_id TEXT NOT NULL REFERENCES users(id), created_at INTEGER NOT NULL
) STRICT;

---------------------------------------------------------------- Routes and trips
CREATE TABLE routes (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE route_customers (
  route_id TEXT NOT NULL REFERENCES routes(id), customer_id TEXT NOT NULL REFERENCES customers(id),
  visit_order INTEGER NOT NULL, PRIMARY KEY (route_id, customer_id)
) STRICT;
CREATE TABLE trips (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE,
  representative_id TEXT NOT NULL REFERENCES representatives(id),
  warehouse_id TEXT NOT NULL REFERENCES warehouses(id), route_id TEXT REFERENCES routes(id),
  scheduled_date TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('draft','planned','loading','in_progress','returned','settling','closed','cancelled')),
  opened_at INTEGER, closed_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE trip_customers (
  trip_id TEXT NOT NULL REFERENCES trips(id), customer_id TEXT NOT NULL REFERENCES customers(id),
  visit_order INTEGER NOT NULL, PRIMARY KEY (trip_id, customer_id)
) STRICT;
CREATE TABLE dispatch_orders (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, trip_id TEXT NOT NULL REFERENCES trips(id),
  status TEXT NOT NULL CHECK (status IN ('draft','reserved','loading','loaded','handed_over','cancelled')),
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE dispatch_order_items (
  id TEXT PRIMARY KEY, dispatch_order_id TEXT NOT NULL REFERENCES dispatch_orders(id),
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  requested_qty INTEGER NOT NULL CHECK (requested_qty > 0),
  loaded_qty INTEGER NOT NULL DEFAULT 0 CHECK (loaded_qty >= 0), discrepancy_note TEXT
) STRICT;
CREATE TABLE stock_handovers (
  id TEXT PRIMARY KEY, dispatch_order_id TEXT NOT NULL REFERENCES dispatch_orders(id),
  handed_by TEXT NOT NULL REFERENCES users(id), representative_id TEXT NOT NULL REFERENCES representatives(id),
  confirmation TEXT NOT NULL CHECK (confirmation IN ('device_signature','paper_signature','admin_override')),
  confirmation_note TEXT, handed_at INTEGER NOT NULL
) STRICT;

---------------------------------------------------------------- Inventory ledger
CREATE TABLE stock_accounts (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('warehouse','representative','customer','supplier','loss','adjustment')),
  bucket TEXT NOT NULL CHECK (bucket IN ('sellable','damaged','expired','quarantine','external')),
  warehouse_id TEXT REFERENCES warehouses(id), location_id TEXT REFERENCES warehouse_locations(id),
  representative_id TEXT REFERENCES representatives(id), customer_id TEXT REFERENCES customers(id),
  supplier_id TEXT REFERENCES suppliers(id),
  CHECK ((kind = 'warehouse') = (warehouse_id IS NOT NULL)),
  CHECK ((kind = 'representative') = (representative_id IS NOT NULL)),
  CHECK ((kind = 'customer') = (customer_id IS NOT NULL)),
  CHECK ((kind = 'supplier') = (supplier_id IS NOT NULL))
) STRICT;
CREATE UNIQUE INDEX ux_stock_accounts ON stock_accounts (
  kind, bucket, ifnull(warehouse_id,''), ifnull(location_id,''),
  ifnull(representative_id,''), ifnull(customer_id,''), ifnull(supplier_id,''));

CREATE TABLE inventory_movements (
  id TEXT PRIMARY KEY,
  type TEXT NOT NULL CHECK (type IN ('opening','receive','transfer','handover','return_to_warehouse',
      'sale_delivery','sale_recovery','customer_return','reclassify','count_adjustment','write_off','reversal')),
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  qty INTEGER NOT NULL CHECK (qty > 0),
  from_account_id TEXT NOT NULL REFERENCES stock_accounts(id),
  to_account_id TEXT NOT NULL REFERENCES stock_accounts(id),
  unit_cost_u INTEGER, source_type TEXT NOT NULL, source_id TEXT NOT NULL,
  reverses_id TEXT UNIQUE REFERENCES inventory_movements(id),
  occurred_at INTEGER NOT NULL, posted_at INTEGER NOT NULL, posted_by TEXT NOT NULL REFERENCES users(id),
  CHECK (from_account_id <> to_account_id)
) STRICT;
CREATE INDEX ix_movements_product ON inventory_movements (product_id, posted_at);
CREATE INDEX ix_movements_source ON inventory_movements (source_type, source_id);

-- Projection of the ledger. Written only by the trigger below; rebuildable at any time.
CREATE TABLE stock_balances (
  account_id TEXT NOT NULL REFERENCES stock_accounts(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  product_id TEXT NOT NULL REFERENCES products(id), qty INTEGER NOT NULL,
  PRIMARY KEY (account_id, batch_id)
) STRICT;

CREATE TRIGGER trg_movement_apply AFTER INSERT ON inventory_movements BEGIN
  INSERT OR IGNORE INTO stock_balances VALUES (NEW.from_account_id, NEW.batch_id, NEW.product_id, 0);
  INSERT OR IGNORE INTO stock_balances VALUES (NEW.to_account_id, NEW.batch_id, NEW.product_id, 0);
  UPDATE stock_balances SET qty = qty - NEW.qty WHERE account_id = NEW.from_account_id AND batch_id = NEW.batch_id;
  UPDATE stock_balances SET qty = qty + NEW.qty WHERE account_id = NEW.to_account_id AND batch_id = NEW.batch_id;
END;
-- Warehouses and representatives can never hold less than nothing.
CREATE TRIGGER trg_balance_non_negative AFTER UPDATE OF qty ON stock_balances
WHEN NEW.qty < 0 AND (SELECT kind FROM stock_accounts WHERE id = NEW.account_id) IN ('warehouse','representative')
BEGIN SELECT RAISE(ABORT, 'insufficient_stock'); END;
CREATE TRIGGER trg_movement_no_update BEFORE UPDATE ON inventory_movements
BEGIN SELECT RAISE(ABORT, 'ledger_is_append_only'); END;
CREATE TRIGGER trg_movement_no_delete BEFORE DELETE ON inventory_movements
BEGIN SELECT RAISE(ABORT, 'ledger_is_append_only'); END;

CREATE TABLE stock_reservations (
  id TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES stock_accounts(id),
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  qty INTEGER NOT NULL CHECK (qty > 0), source_type TEXT NOT NULL, source_id TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('active','consumed','released')), created_at INTEGER NOT NULL
) STRICT;
CREATE TABLE stock_adjustments (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, reason TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('draft','pending','approved','rejected')),
  created_by TEXT NOT NULL REFERENCES users(id), approved_by TEXT REFERENCES users(id), created_at INTEGER NOT NULL
) STRICT;
CREATE TABLE stock_counts (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, warehouse_id TEXT NOT NULL REFERENCES warehouses(id),
  status TEXT NOT NULL CHECK (status IN ('open','counted','posted','cancelled')),
  started_at INTEGER NOT NULL, posted_at INTEGER
) STRICT;
CREATE TABLE stock_count_items (
  id TEXT PRIMARY KEY, stock_count_id TEXT NOT NULL REFERENCES stock_counts(id),
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  expected_qty INTEGER NOT NULL, counted_qty INTEGER, note TEXT
) STRICT;

CREATE VIEW warehouse_stock AS
SELECT a.warehouse_id, a.location_id, a.bucket, b.product_id, b.batch_id, b.qty AS physical_qty,
       ifnull((SELECT sum(r.qty) FROM stock_reservations r WHERE r.account_id = b.account_id
               AND r.batch_id = b.batch_id AND r.status = 'active'), 0) AS reserved_qty
FROM stock_balances b JOIN stock_accounts a ON a.id = b.account_id WHERE a.kind = 'warehouse';
CREATE VIEW representative_stock AS
SELECT a.representative_id, a.bucket, b.product_id, b.batch_id, b.qty
FROM stock_balances b JOIN stock_accounts a ON a.id = b.account_id WHERE a.kind = 'representative';

---------------------------------------------------------------- Sync (inbound operations)
CREATE TABLE sync_sessions (
  id TEXT PRIMARY KEY, device_id TEXT NOT NULL REFERENCES registered_devices(id),
  started_at INTEGER NOT NULL, finished_at INTEGER, uploaded INTEGER NOT NULL DEFAULT 0,
  downloaded INTEGER NOT NULL DEFAULT 0, outcome TEXT CHECK (outcome IN ('complete','partial','failed'))
) STRICT;
-- The submitted operation is stored exactly as received and never edited.
CREATE TABLE sync_operations (
  op_id TEXT PRIMARY KEY, device_id TEXT NOT NULL REFERENCES registered_devices(id),
  representative_id TEXT NOT NULL REFERENCES representatives(id), trip_id TEXT REFERENCES trips(id),
  device_seq INTEGER NOT NULL, type TEXT NOT NULL, schema_version INTEGER NOT NULL,
  device_created_at INTEGER NOT NULL, received_at INTEGER NOT NULL,
  payload TEXT NOT NULL, payload_sha256 TEXT NOT NULL, signature BLOB NOT NULL,
  state TEXT NOT NULL CHECK (state IN ('received','under_review','clarification','flagged','approved','rejected','conflict')),
  state_changed_at INTEGER NOT NULL,
  UNIQUE (device_id, device_seq)
) STRICT;
CREATE TRIGGER trg_operation_immutable BEFORE UPDATE OF
  op_id, device_id, representative_id, trip_id, device_seq, type, schema_version,
  device_created_at, received_at, payload, payload_sha256, signature ON sync_operations
BEGIN SELECT RAISE(ABORT, 'submitted_operation_is_immutable'); END;
CREATE TRIGGER trg_operation_no_delete BEFORE DELETE ON sync_operations
BEGIN SELECT RAISE(ABORT, 'submitted_operation_is_immutable'); END;
CREATE TABLE sync_attachments (
  id TEXT PRIMARY KEY, op_id TEXT NOT NULL, kind TEXT NOT NULL, sha256 TEXT NOT NULL,
  size_bytes INTEGER NOT NULL, received_bytes INTEGER NOT NULL DEFAULT 0, path TEXT,
  status TEXT NOT NULL CHECK (status IN ('expected','partial','complete','corrupt'))
) STRICT;
CREATE TABLE sync_cursors (
  device_id TEXT PRIMARY KEY REFERENCES registered_devices(id),
  acked_change_seq INTEGER NOT NULL, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE sync_errors (
  id TEXT PRIMARY KEY, device_id TEXT, op_id TEXT, code TEXT NOT NULL, detail TEXT, occurred_at INTEGER NOT NULL
) STRICT;
-- Outbound feed. representative_id NULL = visible to every representative.
CREATE TABLE change_log (
  seq INTEGER PRIMARY KEY AUTOINCREMENT, representative_id TEXT REFERENCES representatives(id),
  entity TEXT NOT NULL, entity_id TEXT NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('upsert','remove')), changed_at INTEGER NOT NULL
) STRICT;

---------------------------------------------------------------- Sales
CREATE TABLE sales_promotions (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL CHECK (kind IN ('buy_x_get_y','quantity_price','percentage')),
  rule_json TEXT NOT NULL, starts_at INTEGER NOT NULL, ends_at INTEGER, archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE discounts (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, max_bp INTEGER NOT NULL CHECK (max_bp BETWEEN 0 AND 10000),
  customer_category TEXT, product_id TEXT REFERENCES products(id), updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE sales_invoices (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  customer_id TEXT NOT NULL REFERENCES customers(id), representative_id TEXT REFERENCES representatives(id),
  warehouse_id TEXT REFERENCES warehouses(id), trip_id TEXT REFERENCES trips(id),
  payment_terms TEXT NOT NULL CHECK (payment_terms IN ('cash','credit','partial')),
  status TEXT NOT NULL CHECK (status IN ('pending_review','posted','rejected','reversed')),
  delivery_status TEXT NOT NULL CHECK (delivery_status IN ('delivered','not_delivered','exception','recovered')),
  subtotal INTEGER NOT NULL, discount_total INTEGER NOT NULL, tax_total INTEGER NOT NULL, total INTEGER NOT NULL,
  reverses_id TEXT UNIQUE REFERENCES sales_invoices(id),
  issued_at INTEGER NOT NULL, posted_at INTEGER
) STRICT;
-- Full price snapshot: history is never recalculated from current prices.
CREATE TABLE sales_invoice_items (
  id TEXT PRIMARY KEY, invoice_id TEXT NOT NULL REFERENCES sales_invoices(id), line_no INTEGER NOT NULL,
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  product_name_snapshot TEXT NOT NULL, unit_id TEXT NOT NULL REFERENCES units(id),
  unit_factor INTEGER NOT NULL CHECK (unit_factor > 0), unit_qty INTEGER NOT NULL CHECK (unit_qty > 0),
  base_qty INTEGER NOT NULL CHECK (base_qty > 0),
  list_price INTEGER NOT NULL, unit_price INTEGER NOT NULL CHECK (unit_price >= 0),
  price_source TEXT NOT NULL CHECK (price_source IN ('list','customer','quantity','promotion','override')),
  discount INTEGER NOT NULL DEFAULT 0 CHECK (discount >= 0), tax_rate_bp INTEGER NOT NULL,
  tax INTEGER NOT NULL, line_total INTEGER NOT NULL, promotion_id TEXT REFERENCES sales_promotions(id),
  is_free INTEGER NOT NULL DEFAULT 0 CHECK (is_free IN (0,1)),
  UNIQUE (invoice_id, line_no), CHECK (base_qty = unit_qty * unit_factor)
) STRICT;

---------------------------------------------------------------- Finance
CREATE TABLE cashboxes (
  id TEXT PRIMARY KEY, name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('cashbox','bank','representative_custody')),
  representative_id TEXT UNIQUE REFERENCES representatives(id), archived_at INTEGER,
  CHECK ((kind = 'representative_custody') = (representative_id IS NOT NULL))
) STRICT;
CREATE TABLE collections (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  customer_id TEXT NOT NULL REFERENCES customers(id), representative_id TEXT REFERENCES representatives(id),
  amount INTEGER NOT NULL CHECK (amount > 0),
  method TEXT NOT NULL CHECK (method IN ('cash','bank_transfer')), bank_reference TEXT,
  status TEXT NOT NULL CHECK (status IN ('pending_review','posted','rejected','reversed')),
  collected_at INTEGER NOT NULL, posted_at INTEGER
) STRICT;
CREATE TABLE invoice_payments (
  id TEXT PRIMARY KEY, invoice_id TEXT NOT NULL REFERENCES sales_invoices(id),
  collection_id TEXT NOT NULL REFERENCES collections(id), amount INTEGER NOT NULL CHECK (amount > 0),
  UNIQUE (invoice_id, collection_id)
) STRICT;
CREATE TABLE expense_categories (
  id TEXT PRIMARY KEY, name_ar TEXT NOT NULL, name_en TEXT, archived_at INTEGER, updated_at INTEGER NOT NULL
) STRICT;
CREATE TABLE expenses (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  category_id TEXT NOT NULL REFERENCES expense_categories(id), representative_id TEXT REFERENCES representatives(id),
  amount INTEGER NOT NULL CHECK (amount > 0), description TEXT,
  status TEXT NOT NULL CHECK (status IN ('pending_review','posted','rejected','reversed')),
  spent_at INTEGER NOT NULL, posted_at INTEGER
) STRICT;
-- Append-only. amount > 0 increases the money held by the cash account.
CREATE TABLE cash_transactions (
  id TEXT PRIMARY KEY, cashbox_id TEXT NOT NULL REFERENCES cashboxes(id), amount INTEGER NOT NULL CHECK (amount <> 0),
  voucher_type TEXT NOT NULL CHECK (voucher_type IN ('receipt','payment','transfer','opening','shortage','overage','reversal')),
  voucher_no TEXT NOT NULL, source_type TEXT NOT NULL, source_id TEXT NOT NULL,
  reverses_id TEXT UNIQUE REFERENCES cash_transactions(id),
  posted_at INTEGER NOT NULL, posted_by TEXT NOT NULL REFERENCES users(id)
) STRICT;
-- Append-only. amount > 0 increases what the customer owes.
CREATE TABLE customer_account_transactions (
  id TEXT PRIMARY KEY, customer_id TEXT NOT NULL REFERENCES customers(id), amount INTEGER NOT NULL CHECK (amount <> 0),
  type TEXT NOT NULL CHECK (type IN ('opening','invoice','collection','return_credit','reversal','adjustment')),
  source_type TEXT NOT NULL, source_id TEXT NOT NULL,
  reverses_id TEXT UNIQUE REFERENCES customer_account_transactions(id),
  posted_at INTEGER NOT NULL, posted_by TEXT NOT NULL REFERENCES users(id)
) STRICT;
CREATE UNIQUE INDEX ux_cat_source ON customer_account_transactions (source_type, source_id, type);
CREATE UNIQUE INDEX ux_cash_source ON cash_transactions (source_type, source_id, cashbox_id, voucher_type);
CREATE TRIGGER trg_cash_no_update BEFORE UPDATE ON cash_transactions BEGIN SELECT RAISE(ABORT, 'ledger_is_append_only'); END;
CREATE TRIGGER trg_cash_no_delete BEFORE DELETE ON cash_transactions BEGIN SELECT RAISE(ABORT, 'ledger_is_append_only'); END;
CREATE TRIGGER trg_cat_no_update BEFORE UPDATE ON customer_account_transactions BEGIN SELECT RAISE(ABORT, 'ledger_is_append_only'); END;
CREATE TRIGGER trg_cat_no_delete BEFORE DELETE ON customer_account_transactions BEGIN SELECT RAISE(ABORT, 'ledger_is_append_only'); END;
CREATE VIEW customer_balances AS
SELECT customer_id, sum(amount) AS balance, max(posted_at) AS last_posted_at
FROM customer_account_transactions GROUP BY customer_id;

---------------------------------------------------------------- Visits and returns
CREATE TABLE customer_visits (
  id TEXT PRIMARY KEY, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  customer_id TEXT NOT NULL REFERENCES customers(id), representative_id TEXT NOT NULL REFERENCES representatives(id),
  trip_id TEXT REFERENCES trips(id), checked_in_at INTEGER NOT NULL, checked_out_at INTEGER,
  latitude REAL, longitude REAL,
  outcome TEXT NOT NULL CHECK (outcome IN ('sale','no_sale','closed','not_visited')), reason TEXT, note TEXT
) STRICT;
CREATE TABLE returns (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  customer_id TEXT NOT NULL REFERENCES customers(id), invoice_id TEXT REFERENCES sales_invoices(id),
  representative_id TEXT REFERENCES representatives(id), trip_id TEXT REFERENCES trips(id),
  status TEXT NOT NULL CHECK (status IN ('pending_review','posted','rejected','reversed')),
  credit_total INTEGER NOT NULL CHECK (credit_total >= 0), returned_at INTEGER NOT NULL, posted_at INTEGER
) STRICT;
CREATE TABLE return_items (
  id TEXT PRIMARY KEY, return_id TEXT NOT NULL REFERENCES returns(id),
  invoice_item_id TEXT REFERENCES sales_invoice_items(id),
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  base_qty INTEGER NOT NULL CHECK (base_qty > 0), credit INTEGER NOT NULL CHECK (credit >= 0),
  reason TEXT NOT NULL,
  declared_condition TEXT NOT NULL CHECK (declared_condition IN ('sellable','damaged','expired')),
  approved_condition TEXT CHECK (approved_condition IN ('sellable','damaged','expired'))
) STRICT;

---------------------------------------------------------------- Settlement
CREATE TABLE daily_settlements (
  id TEXT PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  representative_id TEXT NOT NULL REFERENCES representatives(id), trip_id TEXT NOT NULL REFERENCES trips(id),
  status TEXT NOT NULL CHECK (status IN ('open','submitted','under_review','approved','rejected')),
  expected_cash INTEGER NOT NULL, actual_cash INTEGER, credit_sales INTEGER NOT NULL DEFAULT 0,
  expenses_total INTEGER NOT NULL DEFAULT 0, note TEXT, approved_by TEXT REFERENCES users(id), approved_at INTEGER
) STRICT;
CREATE UNIQUE INDEX ux_settlement_trip ON daily_settlements (trip_id) WHERE status <> 'rejected';
CREATE TABLE settlement_items (
  id TEXT PRIMARY KEY, settlement_id TEXT NOT NULL REFERENCES daily_settlements(id),
  product_id TEXT NOT NULL REFERENCES products(id), batch_id TEXT NOT NULL REFERENCES batches(id),
  opening_qty INTEGER NOT NULL, received_qty INTEGER NOT NULL, sold_qty INTEGER NOT NULL,
  customer_returned_qty INTEGER NOT NULL, damaged_qty INTEGER NOT NULL, returned_to_warehouse_qty INTEGER NOT NULL, recovered_qty INTEGER NOT NULL,
  expected_qty INTEGER NOT NULL, counted_qty INTEGER
) STRICT;
CREATE TABLE settlement_discrepancies (
  id TEXT PRIMARY KEY, settlement_id TEXT NOT NULL REFERENCES daily_settlements(id),
  kind TEXT NOT NULL CHECK (kind IN ('cash','stock')), product_id TEXT REFERENCES products(id),
  difference INTEGER NOT NULL CHECK (difference <> 0), explanation TEXT,
  resolution TEXT CHECK (resolution IN ('charge_representative','write_off','carry_forward','corrected')),
  resolved_by TEXT REFERENCES users(id), resolved_at INTEGER
) STRICT;
CREATE TRIGGER trg_settlement_requires_resolution BEFORE UPDATE OF status ON daily_settlements
WHEN NEW.status = 'approved' AND EXISTS (SELECT 1 FROM settlement_discrepancies
  WHERE settlement_id = NEW.id AND (resolution IS NULL OR explanation IS NULL))
BEGIN SELECT RAISE(ABORT, 'unresolved_discrepancy'); END;

---------------------------------------------------------------- Approval
CREATE TABLE approval_requests (
  id TEXT PRIMARY KEY, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  subject_type TEXT NOT NULL, subject_id TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('open','clarification','flagged','approved','rejected')),
  warnings_json TEXT NOT NULL DEFAULT '[]', created_at INTEGER NOT NULL, decided_at INTEGER
) STRICT;
CREATE TABLE approval_actions (
  id TEXT PRIMARY KEY, request_id TEXT NOT NULL REFERENCES approval_requests(id),
  action TEXT NOT NULL CHECK (action IN ('approve','reject','request_clarification','clarify','flag','unflag')),
  reason TEXT, user_id TEXT NOT NULL REFERENCES users(id), acted_at INTEGER NOT NULL,
  CHECK (action <> 'reject' OR length(trim(ifnull(reason,''))) > 0)
) STRICT;
CREATE TABLE operation_revisions (
  id TEXT PRIMARY KEY, original_op_id TEXT NOT NULL REFERENCES sync_operations(op_id),
  correction_type TEXT NOT NULL, correction_id TEXT NOT NULL, reason TEXT NOT NULL,
  user_id TEXT NOT NULL REFERENCES users(id), created_at INTEGER NOT NULL
) STRICT;

---------------------------------------------------------------- Audit and licensing
CREATE TABLE audit_logs (
  seq INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, user_id TEXT, device_id TEXT,
  action TEXT NOT NULL, entity TEXT, entity_id TEXT, detail_json TEXT,
  prev_hash TEXT NOT NULL, hash TEXT NOT NULL UNIQUE
) STRICT;
CREATE TRIGGER trg_audit_no_update BEFORE UPDATE ON audit_logs BEGIN SELECT RAISE(ABORT, 'audit_is_append_only'); END;
CREATE TRIGGER trg_audit_no_delete BEFORE DELETE ON audit_logs BEGIN SELECT RAISE(ABORT, 'audit_is_append_only'); END;
CREATE TABLE license_records (
  license_id TEXT PRIMARY KEY, sequence INTEGER NOT NULL, customer_ref TEXT NOT NULL,
  payload BLOB NOT NULL, signature BLOB NOT NULL, key_id TEXT NOT NULL,
  imported_at INTEGER NOT NULL, status TEXT NOT NULL CHECK (status IN ('active','superseded','revoked'))
) STRICT;
CREATE TABLE license_activation_history (
  id TEXT PRIMARY KEY, license_id TEXT, event TEXT NOT NULL, fingerprint_json TEXT, at INTEGER NOT NULL
) STRICT;
CREATE TABLE license_audit_logs (
  id TEXT PRIMARY KEY, event TEXT NOT NULL, detail TEXT, at INTEGER NOT NULL
) STRICT;
