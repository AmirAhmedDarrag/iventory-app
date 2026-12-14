# Database Relationships (desktop)

**Status: design draft (Phase 1).** Main relationships only; all foreign keys are in [desktop.drift](../packages/data/lib/src/desktop.drift).

## Catalog and inventory
```mermaid
erDiagram
  categories ||--o{ products : groups
  products ||--o{ product_units : "sold in"
  units ||--o{ product_units : defines
  product_units ||--o{ product_prices : priced
  products ||--o{ batches : has
  batches ||--o{ inventory_movements : moves
  stock_accounts ||--o{ inventory_movements : "from / to"
  stock_accounts ||--o{ stock_balances : holds
  warehouses ||--o{ stock_accounts : owns
  representatives ||--o{ stock_accounts : owns
  customers ||--o{ stock_accounts : owns
```

## Distribution and sales
```mermaid
erDiagram
  representatives ||--o{ trips : runs
  routes ||--o{ trips : follows
  trips ||--o{ dispatch_orders : loads
  dispatch_orders ||--|{ dispatch_order_items : contains
  dispatch_orders ||--o{ stock_handovers : confirms
  trips ||--o{ prepared_invoices : "carries on paper"
  prepared_invoices ||--|{ prepared_invoice_items : contains
  trips ||--o{ sales_invoices : during
  customers ||--o{ sales_invoices : buys
  sales_invoices ||--|{ sales_invoice_items : contains
  sales_invoices ||--o{ invoice_payments : "paid by"
  collections ||--o{ invoice_payments : allocates
  sales_invoices ||--o{ returns : "returned from"
  returns ||--|{ return_items : contains
  trips ||--o| daily_settlements : closes
  daily_settlements ||--o{ settlement_discrepancies : records
```

## Sync, approval, money
```mermaid
erDiagram
  registered_devices ||--o{ sync_operations : sends
  sync_operations ||--o| approval_requests : reviewed
  approval_requests ||--o{ approval_actions : history
  sync_operations ||--o| sales_invoices : creates
  sync_operations ||--o| collections : creates
  sync_operations ||--o| returns : creates
  sync_operations ||--o| expenses : creates
  sync_operations ||--o{ operation_revisions : corrected
  customers ||--o{ customer_account_transactions : owes
  cashboxes ||--o{ cash_transactions : records
  representatives ||--o| cashboxes : "cash custody"
```
Ledger rows point to their source with `source_type` + `source_id`.
