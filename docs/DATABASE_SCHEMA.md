# Database Schema

**Status: design draft (Phase 1).** The SQL files are the detailed definition:

- [packages/data/lib/src/desktop.drift](../packages/data/lib/src/desktop.drift): central database (authoritative)
- [packages/data/lib/src/representative.drift](../packages/data/lib/src/representative.drift): phone database (authoritative)
- [schema/license_admin.sql](schema/license_admin.sql): licence administration, design only until Phase 8

After changing a `.drift` file, run `dart run build_runner build` in `packages/data`.

## Conventions
UUIDv7 text ids · UTC epoch-millisecond timestamps · integer piasters · integer base-unit quantities · basis points · `STRICT` tables · foreign keys on · WAL, `synchronous=FULL` on the desktop · archive instead of delete.

## Integrity enforced by the database itself
| Rule | Mechanism |
|---|---|
| Stock changes only through movements | `stock_balances` filled by trigger from `inventory_movements` |
| No negative warehouse or representative stock | trigger aborts the whole movement |
| Ledgers and audit log are append-only | update/delete triggers |
| Submitted operations are immutable | column-level update trigger, no delete |
| No double posting | unique source keys on ledgers, unique `op_id` on documents, unique `reverses_id` |
| Rejection needs a reason | `CHECK` on `approval_actions` |
| Settlement cannot be approved with open discrepancies | trigger |

A trigger cannot stop code from writing `stock_balances` directly; only the ledger repository may touch it, and a startup/maintenance check compares balances with a rebuild from the ledger.

## Domains (desktop)
| Domain | Tables |
|---|---|
| Identity | users, roles, permissions, role_permissions, user_devices, registered_devices, audit_logs |
| Catalog | products, categories, brands, units, product_units, product_prices, customer_prices, batches |
| Inventory | warehouses, warehouse_locations, suppliers, stock_accounts, inventory_movements, stock_balances, stock_reservations, stock_adjustments, stock_adjustment_items, stock_counts, stock_count_items |
| Customers | customers, customer_addresses, customer_visits, customer_notes |
| Trips | representatives, routes, route_customers, trips, trip_customers, dispatch_orders, dispatch_order_items, stock_handovers |
| Sales | prepared_invoices, prepared_invoice_items, sales_invoices, sales_invoice_items, invoice_payments, sales_promotions, discounts |
| Finance | collections, expenses, expense_categories, cashboxes, cash_transactions, customer_account_transactions |
| Returns | returns, return_items |
| Settlement | daily_settlements, settlement_items, settlement_discrepancies |
| Sync | sync_sessions, sync_operations, sync_cursors, sync_errors, sync_attachments, change_log |
| Approval | approval_requests, approval_actions, operation_revisions |
| Licensing | license_records, license_activation_history, license_audit_logs |
| System | application_settings, database_migrations, backup_history, app_versions, document_sequences |

## Differences from the requested table list
| Requested | Designed as | Reason |
|---|---|---|
| warehouse_stock, representative_stock | views over `stock_balances` | one ledger, no second set of counters to drift |
| customer_balances | view over `customer_account_transactions` | same |
| — | brands, suppliers, stock_accounts, change_log, document_sequences | needed by the features or the protocol |

## Migrations
The desktop schema is at version 8 (5 added each user's own permissions, 6 where each user signs in from, 7 `purchase_papers` and `purchase_paper_items`, a note on sales, the warehouse, note, unit, price and discount of returns taken at the office, `office_entries`: what office users enter on their phones, waiting on the phone and with its answer and the reason on the desktop, where it is `held` until approved; and `users.entries_wait`: whether what this user enters on a phone waits for approval; 8 a customer for every supplier under the same id, and vouchers of the kinds `note_from` and `note_to`), the phone's at version 1. The desktop copies its database to `backups/` in its data folder before upgrading it. Migrations are forward-only and numbered, tested from every released version with fixture data; an automatic verified backup runs before any migration; the app refuses to open a database newer than itself.
