# Requirements

The product owner's original brief, verbatim.

````text
MASTER PROMPT — Commercial Offline Warehouse & Distribution Management System
1. Your Role
Act as a complete senior product engineering team consisting of:

* Senior Product Architect
* Senior Flutter Desktop Developer
* Senior Flutter Mobile Developer
* Senior Database Architect
* Senior Offline-First & Synchronization Engineer
* Senior UI/UX Designer
* Senior Security Engineer
* Senior QA Engineer
* Senior Brand Strategist

Your task is to design and build a complete, production-ready, commercially distributable Warehouse & Distribution Management System.
This is not a prototype, demo, or UI-only project. Build a real business application with reliable inventory management, sales, distribution, financial operations, offline functionality, synchronization, approval workflows, device management, and licensing.
Do not start coding immediately. First inspect the repository, existing files, project structure, documentation, available assets, and development environment. Understand what already exists before making architectural or implementation decisions.
2. Product Overview
Build a commercial product consisting of three separate Flutter applications:
Application A — Desktop Management System
Platforms:

* Windows
* macOS

Purpose:
The central management application used by the warehouse/company administrator.
Responsibilities:

* Manage products, warehouses, customers, representatives, inventory, sales, finance, distribution, and reports.
* Run the local API server.
* Store the central database.
* Receive and synchronize mobile representative operations.
* Review and approve/reject submitted operations.
* Manage stock, financial records, and end-of-day settlements.
* Perform backup and restore.
* Validate the commercial license issued through the separate License Administration Mobile App.

Application B — Representative Mobile App
Platforms:

* Android
* iOS

Purpose:
Used by sales and distribution representatives throughout their working day.
Responsibilities:

* Work completely offline.
* Access assigned customers, routes, products, prices, and stock.
* Create sales invoices.
* Record collections, returns, expenses, and visits.
* Manage representative stock.
* Store all operations locally.
* Synchronize with the Desktop Management System when connected to the warehouse's local Wi-Fi network.

Application C — License Administration Mobile App
Platforms:

* Android
* iOS

Purpose:
A separate private mobile application used exclusively by the product owner (me) to manage commercial customer licenses and issue licenses for the Desktop Management System.
Important architectural decision: The License Administration Tool MUST be a mobile application, not a desktop application.
This application is separate from both the Desktop Management System and the Representative Mobile App.
It is a private administration tool and must not be included as a feature inside the customer-facing warehouse management system.
Its primary responsibility is to issue, manage, renew, revoke, and reissue signed licenses that customers use to activate their Desktop Management System.
The license administration application must be designed for the product owner, not ordinary warehouse customers.
3. Critical Offline-First Architecture
The entire warehouse and distribution system must work without cloud infrastructure or a permanent internet connection.
The Desktop Management System is the central source of truth.
The Representative Mobile App must be fully operational offline.
The Desktop application runs a local API server only while the desktop application is running.
When the desktop application closes, its local API server must stop accepting connections.
Synchronization scenario

1. The representative starts the working day.
2. The representative connects to the warehouse Wi-Fi network.
3. The mobile application discovers and connects to the Desktop Management System.
4. It downloads the assigned products, prices, customers, routes, trips, stock assignments, and required reference data.
5. The representative leaves the warehouse.
6. The representative works all day without internet or warehouse connectivity.
7. All invoices, collections, returns, expenses, visits, and other operations are stored locally.
8. The representative returns to the warehouse.
9. The mobile application connects to the Desktop Management System again.
10. The synchronization process uploads all pending operations.
11. The Desktop Management System durably stores received operations.
12. Uploaded operations enter the Approval Center.
13. The administrator reviews and approves or rejects each operation.
14. Approved decisions and updated business data are synchronized back to the representative's mobile device.

Synchronization direction
Implement true bidirectional synchronization:
Desktop → Mobile

* Products
* Categories
* Units
* Prices
* Customer-specific prices
* Customers
* Customer balances
* Routes
* Trips
* Assigned orders
* Representative stock
* Business settings
* Permissions
* Approval decisions
* Relevant updates

Mobile → Desktop

* Sales invoices
* Collections
* Returns
* Expenses
* Customer visits
* Customer notes
* New customer requests
* Stock discrepancies
* End-of-day settlements
* Supporting attachments
* Other supported representative operations

Never assume that a successful upload means the operation is approved.
Keep receiving, reviewing, approving, rejecting, and posting as separate states.
4. Desktop Application — Complete Feature Scope
4.1 Dashboard
Create a professional management dashboard containing:

* Total inventory value
* Number of products
* Number of warehouses
* Today's sales
* Monthly sales
* Today's collections
* Pending approvals
* Active representatives
* Active trips
* Low-stock products
* Products approaching expiration
* Best-selling products
* Representative performance
* Recent transactions
* Important alerts

All dashboard values must come from actual database records.
4.2 Product Management
Implement complete product management:

* Create, edit, archive, and view products.
* Arabic and English names.
* SKU.
* Barcode.
* Product images.
* Categories.
* Brands.
* Multiple units.
* Unit conversion.
* Purchase price.
* Selling price.
* Minimum stock.
* Customer-specific prices.
* Batch tracking.
* Expiration dates.
* Product status.
* Product movement history.

Support different units such as piece, box, carton, and package.
Unit conversion must be accurate and consistently applied throughout inventory, sales, returns, and reporting.
4.3 Warehouse Management
Support multiple warehouses.
Features:

* Warehouse creation and management.
* Separate stock balances.
* Storage locations.
* Supplier receiving.
* Warehouse transfers.
* Stock issuing.
* Stock counting.
* Inventory adjustments.
* Damaged stock.
* Expired stock.
* Inventory movement history.
* Inventory valuation.
* Stock reservations.
* Physical, reserved, and available quantities.

All inventory changes must be recorded through an inventory movement ledger.
Never update stock balances directly without recording the corresponding movement.
4.4 Customer Management
Customer records should include:

* Customer name.
* Phone numbers.
* Address.
* Geographic location.
* Customer category.
* Assigned representative.
* Special prices.
* Credit limit.
* Outstanding balance.
* Account statement.
* Sales history.
* Collections history.
* Returns history.
* Visits history.
* Notes and attachments.

4.5 Representative Management
Manage representatives with:

* User accounts.
* Roles and permissions.
* Registered devices.
* Assigned warehouse.
* Assigned routes.
* Assigned customers.
* Sales targets.
* Collection targets.
* Discount limits.
* Price permissions.
* Performance reports.
* Trip history.
* Daily settlements.

4.6 Distribution and Trip Management
Implement:

* Create trips.
* Assign representatives.
* Assign warehouses.
* Define schedules.
* Assign routes.
* Define customer visit order.
* Create dispatch orders.
* Select products and quantities.
* Prepare loading operations.
* Hand over stock.
* Track trip status.
* Close trips.

4.7 Loading and Dispatch
Implement a complete loading workflow:

* Create loading orders.
* Select products and quantities.
* Barcode scanning.
* Verify requested versus loaded quantities.
* Confirm loading by the representative.
* Transfer stock responsibility from warehouse to representative.
* Support partial loading.
* Record discrepancies.

Every stock handover must be traceable.
4.8 Sales Management
Support:

* Sales invoices.
* Unique invoice numbers.
* Customer selection.
* Product selection.
* Multiple units.
* Quantities.
* Selling prices.
* Discounts.
* Configurable taxes.
* Cash sales.
* Credit sales.
* Partial payments.
* Invoice printing.
* PDF generation.
* Invoice history.
* Invoice cancellation through reversal operations.

Pricing features:

* Customer-specific prices.
* Quantity-based pricing.
* Promotions.
* Buy X Get Y.
* Maximum discount rules.
* Minimum selling price.
* Representative discount permissions.

Store a complete price and discount snapshot at the time of invoice creation.
Never silently recalculate historical invoice values using current prices.
4.9 Returns Management
Support customer returns:

* Link returns to original invoices when applicable.
* Select products and quantities.
* Record return reasons.
* Record product condition.
* Upload images.
* Submit for approval.
* Generate return receipts.

Returned products must not automatically become sellable stock.
Only approved returns classified as sellable may increase available inventory.
Damaged or expired products must remain outside sellable stock.
4.10 Finance Management
Implement:

* Cashboxes.
* Customer balances.
* Customer account statements.
* Collections.
* Partial collections.
* Cash receipts.
* Manually recorded bank transfers.
* Expenses.
* Expense categories.
* Receipt vouchers.
* Payment vouchers.
* Customer debts.
* Representative settlement.

Every financial transaction must have an auditable record.
4.11 Approval Center
This is a critical module.
Every operation submitted by a representative must enter the Approval Center when the business rules require approval.
Supported operations:

* Sales invoices.
* Collections.
* Returns.
* Expenses.
* Customer requests.
* Inventory adjustments.
* Daily settlements.

Display:

* Representative.
* Registered device.
* Trip.
* Customer.
* Operation timestamp.
* Products.
* Quantities.
* Prices.
* Discounts.
* Total amount.
* Payment details.
* Notes.
* Attachments.
* Validation warnings.
* Related operations.

Available actions:

* Approve.
* Reject.
* Request Clarification.
* Flag for Investigation.

A rejection must require a reason.
Never modify the original submitted operation during review.
Corrections must be recorded as separate adjustment or correction operations with a complete audit trail.
Important approval rules

* Received does not mean Approved.
* Received operations must not automatically affect finalized accounting balances.
* Collections must not enter the final cashbox balance before approval.
* Returns must not increase sellable inventory before approval.
* Sales must not be finalized as approved sales before approval.

However, physical stock accountability must remain separate from financial approval.
For example, rejecting an invoice must not erase the fact that physical goods were already handed to a representative or delivered to a customer.
Track physical stock custody and financial posting independently.
4.12 End-of-Day Settlement
Create a comprehensive daily settlement workflow.
Include:

* Opening representative stock.
* Additional received stock.
* Sold quantities.
* Returned quantities.
* Damaged quantities.
* Remaining stock.
* Collections.
* Credit sales.
* Expenses.
* Expected cash.
* Actual cash.
* Cash discrepancies.
* Stock discrepancies.
* Notes.
* Supporting documents.
* Review and approval status.

Do not allow unexplained discrepancies to disappear during settlement.
4.13 Reports
Provide reports for:

* Inventory.
* Inventory movements.
* Sales.
* Customers.
* Representatives.
* Collections.
* Returns.
* Expenses.
* Profitability.
* Best-selling products.
* Slow-moving products.
* Expiring products.
* Daily settlements.
* Pending approvals.
* Rejected operations.
* Synchronization activity.

Support PDF and Excel export.
4.14 Sync and Device Center
Display:

* Registered devices.
* Connected devices.
* Representative name.
* Device name.
* Last connection.
* Last successful synchronization.
* Pending operations.
* Received operations.
* Failed operations.
* Synchronization progress.
* Error details.
* Device authorization status.

Support retry and recovery mechanisms.
4.15 Backup and Restore
Implement:

* Automatic daily backups.
* Manual backups.
* Backups before database migrations and application updates.
* Configurable backup locations.
* External drive and USB backup.
* Backup history.
* Backup integrity verification.
* Restore workflow.

Use SQLite's supported backup mechanisms.
Never perform unsafe copies of an actively changing SQLite database file.
5. Representative Mobile Application
The representative application must be designed for real-world daily use with minimal steps and excellent offline reliability.
5.1 Authentication and Device Registration
Implement:

* Login.
* Device registration.
* Device authorization.
* Secure offline session.
* Logout.
* Revocation handling during synchronization.

Only authorized devices should be allowed to synchronize.
5.2 Mobile Dashboard
Display:

* Current trip.
* Assigned customers.
* Planned visits.
* Today's sales.
* Today's collections.
* Returns.
* Remaining representative stock.
* Pending operations.
* Synchronization status.
* Sales targets.
* Collection targets.

5.3 Routes and Customer Visits
Implement:

* Assigned customers.
* Route order.
* Customer details.
* Outstanding balance.
* Previous transactions.
* Check-in and check-out.
* Visit status.
* Notes.
* Reasons for incomplete visits.
* Customer photos or supporting images.
* New customer requests.

GPS and map functionality should be optional and must not prevent offline business operations.
5.4 Offline Sales
The representative must be able to create invoices without any network connection.
Features:

* Search by product name.
* Search by SKU.
* Barcode scanning.
* Customer selection.
* Shopping cart.
* Unit selection.
* Quantity entry.
* Authorized discounts.
* Total calculation.
* Cash payment.
* Credit payment.
* Partial payment.
* Local invoice numbering.
* PDF receipt.
* Invoice sharing.

Validate prices, discounts, available representative stock, and quantities locally using the latest synchronized business rules.
The Desktop server must revalidate everything when receiving operations.
5.5 Representative Stock
Display:

* Assigned stock.
* Available stock.
* Sold stock.
* Returned stock.
* Damaged stock.
* Remaining stock.
* Stock movement history.

Prevent overselling and negative available stock.
5.6 Collections
Support:

* Cash collections.
* Partial collections.
* Payment method.
* Bank transfer reference.
* Receipt generation.
* Customer balance history.

5.7 Returns
Support:

* Customer selection.
* Original invoice selection.
* Product selection.
* Quantity.
* Return reason.
* Product condition.
* Images.
* Receipt.
* Submission for review.

5.8 Expenses
Support:

* Expense category.
* Amount.
* Description.
* Receipt image.
* Date and time.
* Local history.
* Submission for approval.

5.9 Offline Data Reliability
Use a local SQLite database.
All operations must:

* Persist immediately.
* Survive application restarts.
* Be stored in a durable local outbox.
* Have unique operation IDs.
* Support retry.
* Prevent duplicate submission.
* Preserve attachments until acknowledged.

Never require internet access for core business operations.
6. License Administration Mobile App — Critical Requirement
Build a completely separate Flutter mobile application for Android and iOS.
This is the private application used by the product owner to manage commercial licenses for customer installations of the Desktop Management System.
The license is issued FROM this mobile application TO the customer's Desktop Management System.
Do not build a separate Windows/macOS license administration tool.
Do not put license administration inside the Representative Mobile App.
Do not require the customer's desktop application to connect to the internet to validate its license.
6.1 License Administration App Responsibilities
The product owner must be able to:

* Create customer records.
* View all customers.
* Search customers.
* View customer license history.
* Create new licenses.
* Issue licenses.
* Renew licenses.
* Extend expiration dates.
* Revoke licenses.
* Reissue licenses.
* Change allowed device count.
* Manage trial licenses.
* Generate activation codes or signed license files.
* View license status.
* View license issuance history.
* View renewal history.
* View revocation history.

The mobile application must have a secure administrator login.
Only authorized product-owner accounts should access license management.
Protect sensitive signing operations.
6.2 Customer and License Information
A customer record should support:

* Customer name.
* Business name.
* Contact person.
* Phone number.
* Email.
* Address.
* Notes.
* Customer status.
* License history.

Each license should contain:

* Unique license ID.
* Customer ID.
* Product ID.
* License type.
* Start date.
* Expiration date.
* Allowed device count.
* Licensed modules/features.
* License status.
* Issuance timestamp.
* Renewal history.
* Revocation status.
* Device binding information.
* License version.

Support:

* Monthly licenses.
* Quarterly licenses.
* Annual licenses.
* Custom-duration licenses.
* Trial licenses.
* Lifetime licenses.

6.3 Issuing a License to the Customer Desktop
The intended workflow must be:

1. The product owner opens the License Administration Mobile App.
2. The product owner selects an existing customer or creates a new customer.
3. The product owner creates a new license or renews an existing one.
4. The customer's Desktop Management System generates a unique activation request.
5. The customer transfers that request to the product owner using a QR code or activation request file.
6. The product owner scans/imports the request through the License Administration Mobile App.
7. The mobile application validates the request and device information.
8. The product owner selects the license duration, allowed features, and device limits.
9. The mobile application generates a cryptographically signed license file.
10. The customer transfers the generated license file back to the Desktop Management System.
11. The Desktop Management System imports and validates the license locally.
12. If the signature and device binding are valid, the license is activated.

Support QR-based transfer and file-based transfer where practical.
The workflow must not require the product owner and customer to be online at the same time.
6.4 Cryptographic License Security
Use asymmetric digital signatures.
Preferred approach: Ed25519.
The License Administration Mobile App is responsible for signing licenses.
The private signing key must:

* Never be embedded in the Desktop Management System.
* Never be distributed with customer installations.
* Never be stored in plain text.
* Be protected using secure platform storage and an appropriately protected signing environment.
* Never be exposed through logs, exports, or debugging output.

The Desktop Management System must contain only the corresponding public verification key.
The Desktop application must verify:

* License signature.
* Product identity.
* License ID.
* Customer identity.
* Expiration date.
* Start date.
* Device binding.
* Allowed device count.
* Licensed features.
* License version.

A customer must not be able to modify an expiration date, customer identity, or feature permissions without invalidating the signature.
6.5 Device Binding
The Desktop application should generate a stable device fingerprint using multiple suitable device identifiers.
Do not rely on MAC address alone.
Handle:

* Hardware changes.
* Device replacement.
* License reissue.
* Authorized device transfer.

When a customer replaces their computer, the product owner should be able to issue a replacement license through the License Administration Mobile App.
6.6 License Expiration and Offline Validation
The Desktop Management System must validate its license locally.
It must not depend on:

* A cloud license server.
* Continuous internet connectivity.
* Firebase.
* Remote license checks.
* A permanently available API.

When a license expires:

* Preserve all business data.
* Do not delete or corrupt the database.
* Block protected business operations according to the licensing policy.
* Keep license status visible.
* Allow the customer to import a renewed license.
* Allow appropriate data viewing and export where the product policy permits.

Implement practical protection against system clock rollback using last-known trusted timestamps and secure local state.
Do not claim perfect anti-tampering protection on a completely offline computer controlled by the customer.
6.7 License Renewal and Revocation
The License Administration Mobile App must allow the product owner to:

* Extend license duration.
* Issue updated signed licenses.
* Revoke a license.
* Reissue a license.
* Replace a device binding.
* Modify licensed features.

Because the customer's Desktop Management System is completely offline, immediate remote revocation is impossible.
Revocation and renewal must be delivered through a signed updated license, revocation record, or another explicitly supported offline transfer mechanism.
Never introduce hidden internet dependencies.
6.8 License Administration Security and Recovery
Implement:

* Secure administrator authentication.
* Protected signing key storage.
* Backup and recovery strategy for signing keys.
* License issuance audit history.
* Renewal audit history.
* Revocation audit history.
* Protection against unauthorized license generation.
* Validation of imported activation requests.
* Validation of imported license files.

Design the License Administration Mobile App so that it can safely support commercial license management over the long term.
Do not confuse product-owner license administration with the customer's warehouse user roles and permissions.
They are two completely separate security systems.
7. Technical Architecture
7.1 Desktop Technology
Use:

* Flutter Desktop.
* SQLite.
* Dart Shelf or another suitable local HTTP server.
* REST API.
* JSON communication.

SQLite is the initial central database choice for a single desktop writer.
Design the repository and database layers so migration to PostgreSQL remains possible if future deployments require multiple desktop writers or centralized infrastructure.
7.2 Mobile Technology
Use:

* Flutter.
* SQLite.
* Secure credential storage.
* Local file storage for attachments.
* Background-safe synchronization scheduling where platform restrictions permit.

7.3 Desktop Local API Server
The Desktop application must start the local API server when the main application starts.
The server must stop when the application shuts down.
It must:

* Bind to the appropriate local network interface.
* Authenticate devices.
* Authorize each endpoint.
* Validate incoming requests.
* Return structured responses.
* Support paginated and batched synchronization.
* Support attachment transfers.
* Log errors and security events.

Never allow direct access to the desktop SQLite file from mobile devices.
Mobile devices must communicate only through the authenticated local API.
7.4 Local Device Discovery
Support:

* mDNS/Bonjour discovery.
* QR pairing.
* Manual IP configuration as a fallback.

The pairing process must authenticate and register the mobile device.
7.5 Secure Local Communication
Use HTTPS for local communication where practical, with a secure certificate trust and validation strategy suitable for locally managed devices.
Implement:

* Device authentication.
* Device authorization.
* Role-based endpoint permissions.
* Request validation.
* Replay protection.
* Rate limiting.
* Secure session handling.

Never expose unauthenticated business endpoints.
8. Synchronization Engine
Build synchronization as a dedicated, testable module.
Use:

* Transactional Outbox.
* Transactional Inbox.
* Unique UUID operation IDs.
* Batch uploads.
* Per-operation acknowledgments.
* Version and cursor tracking.
* Exponential retry backoff.
* Resumable transfers.
* Chunked attachment uploads.
* Duplicate detection.
* Conflict detection.
* Explicit conflict resolution.

Each operation must include:

* Operation UUID.
* Representative ID.
* Device ID.
* Trip ID when applicable.
* Operation type.
* Local creation timestamp.
* Local sequence number.
* Payload.
* Sync status.
* Retry count.
* Error details.

Do not rely exclusively on mobile device timestamps for final business ordering.
The Desktop system must establish trusted server-side receipt and posting timestamps.
Synchronization states
Use distinct states such as:

* Pending
* Uploading
* Received
* Under Review
* Approved
* Rejected
* Conflict
* Failed

An operation is not synchronized merely because it was transmitted.
Only mark it as successfully received after the Desktop server confirms durable storage.
Never silently overwrite conflicting data.
Preserve original operations and resolve conflicts through explicit business rules.
9. Database Architecture
Use structured, normalized databases with migrations.
Desktop Database
Organize tables into these domains:
Identity

* users
* roles
* permissions
* role_permissions
* user_devices
* registered_devices
* audit_logs

Catalog

* products
* categories
* units
* product_units
* product_prices
* customer_prices
* batches

Inventory

* warehouses
* warehouse_locations
* warehouse_stock
* inventory_movements
* stock_reservations
* stock_adjustments
* stock_counts
* stock_count_items

Customers

* customers
* customer_addresses
* customer_balances
* customer_visits
* customer_notes

Representatives and Trips

* representatives
* routes
* route_customers
* trips
* trip_customers
* dispatch_orders
* dispatch_order_items
* stock_handovers
* representative_stock

Sales

* sales_invoices
* sales_invoice_items
* invoice_payments
* sales_promotions
* discounts

Finance

* collections
* expenses
* expense_categories
* cashboxes
* cash_transactions
* customer_account_transactions

Returns

* returns
* return_items

Settlement

* daily_settlements
* settlement_items
* settlement_discrepancies

Synchronization

* sync_sessions
* sync_operations
* sync_cursors
* sync_errors
* sync_attachments

Approval

* approval_requests
* approval_actions
* operation_revisions

Licensing

* license_records
* license_activation_history
* license_audit_logs

System

* application_settings
* database_migrations
* backup_history
* app_versions

Representative Mobile Database
Include appropriate local tables:

* local_user
* local_products
* local_categories
* local_units
* local_prices
* local_customers
* local_customer_balances
* local_routes
* local_route_customers
* local_trips
* local_dispatch_orders
* local_stock
* local_inventory_movements
* local_invoices
* local_invoice_items
* local_collections
* local_returns
* local_return_items
* local_expenses
* local_visits
* local_settlements
* sync_outbox
* sync_inbox
* sync_history
* local_attachments
* local_settings

License Administration Mobile Database
Create a separate database or appropriately isolated storage layer for:

* license_admin_users
* license_customers
* license_records
* license_devices
* license_issuance_history
* license_renewal_history
* license_revocation_history
* license_activation_requests
* license_signing_metadata
* license_audit_logs

Do not mix License Administration App data with Representative Mobile App data.
Do not store private signing keys in ordinary database records.
10. Inventory and Financial Integrity
Inventory must be ledger-based.
Never calculate stock using loosely related invoice totals.
Maintain separate concepts for:

* Physical stock.
* Reserved stock.
* Available stock.
* Representative custody.
* Damaged stock.
* Expired stock.
* Pending approval quantities.
* Approved inventory movements.

Use a clear representative stock equation, adapted to the actual transaction types:
Opening stock + additional received stock - sold stock - damaged stock - valid stock returned to warehouse = remaining accountable stock.
Customer returns must be handled through a separate controlled process.
Maintain financial posting separately from physical stock custody.
Never allow rejected financial transactions to erase physical movements that already occurred.
All financial and inventory posting operations must be transactional and auditable.
11. UI/UX and Branding Requirements
This is a commercial product.
Do not use generic AI-generated dashboard templates or visually repetitive layouts.
Act as a senior brand strategist and product designer.
11.1 Branding
Develop a professional product identity suitable for the Egyptian market and international expansion.
Responsibilities:

* Research distinctive product names.
* Check reasonable name, domain, and trademark availability where possible.
* Never claim legal trademark clearance without proper verification.
* Recommend a strong product name with reasoning.
* Create primary and secondary logos.
* Create desktop and mobile app icons.
* Create light and dark logo variations.
* Define brand colors.
* Define Arabic and English typography.
* Define iconography and illustration style.
* Create a complete brand guideline.

11.2 Design System First
Before building screens, define:

* Colors.
* Typography.
* Spacing.
* Grid.
* Borders.
* Radius.
* Shadows.
* Icons.
* Buttons.
* Inputs.
* Dropdowns.
* Date pickers.
* Dialogs.
* Bottom sheets.
* Tables.
* Data grids.
* Cards.
* Empty states.
* Loading states.
* Error states.

Use shared reusable components.
Inspect existing components before creating new ones.
Avoid duplicate widgets and inconsistent styling.
11.3 Desktop UX
Optimize for large screens.
Prioritize:

* Professional navigation.
* Data tables.
* Filtering.
* Search.
* Sorting.
* Bulk operations.
* Keyboard navigation.
* Efficient business workflows.

11.4 Mobile UX
Optimize for:

* One-handed use.
* Touch targets.
* Barcode scanning.
* Fast invoice creation.
* Clear stock information.
* Minimal navigation steps.
* Readable Arabic.
* Clear offline and synchronization indicators.

11.5 Localization
Support:

* Arabic.
* English.
* RTL.
* LTR.
* Correct number formatting.
* Correct date formatting.
* Arabic-compatible PDF generation.

Do not treat Arabic support as merely translating labels.
Verify layouts, tables, reports, and printed documents in both directions.
11.6 Branded Documents
Apply product branding to:

* Invoices.
* Receipts.
* Reports.
* Settlement documents.
* Printed summaries.
* PDF exports.

12. Security Requirements
Implement security as a core architectural concern.
Requirements:

* Secure password hashing using Argon2id or a suitable secure alternative.
* Role-based access control.
* Audit logging.
* Authenticated local API.
* Device authorization.
* Request validation.
* Rate limiting.
* Replay protection.
* Secure credential storage on mobile.
* Appropriate encryption of sensitive local data.
* Database file protection.
* Secure backup handling.
* Protected license signing keys.

Critical business validation must happen on the Desktop server, not only in the Flutter UI.
Test:

* Unauthorized devices.
* Invalid credentials.
* Tampered operation payloads.
* Duplicate submissions.
* Replay attempts.
* Unauthorized discounts.
* Negative stock attempts.
* Invalid license signatures.
* Modified license expiration dates.
* Device fingerprint mismatches.
* Backup exposure.
* Database corruption.
* Malformed API requests.

13. Development Workflow
Do not implement everything in one uncontrolled step.
Work in clearly defined phases.
Phase 1 — Discovery and Planning

* Inspect the repository.
* Identify existing code and reusable components.
* Understand the environment.
* Define the product identity.
* Create architecture documentation.
* Design database schemas.
* Define synchronization protocol.
* Define licensing architecture.
* Define business rules.
* Create a phased implementation plan.

Phase 2 — Foundation

* Set up Flutter applications.
* Establish modular architecture.
* Implement database layers.
* Implement migrations.
* Implement authentication.
* Implement RBAC.
* Implement the Desktop local API server.
* Implement device pairing.
* Implement initial security controls.

Phase 3 — Desktop Core

* Dashboard.
* Products.
* Warehouses.
* Customers.
* Representatives.
* Inventory ledger.

Phase 4 — Distribution

* Routes.
* Trips.
* Dispatch.
* Loading.
* Stock handover.

Phase 5 — Representative Mobile App

* Authentication.
* Device registration.
* Offline database.
* Dashboard.
* Customers.
* Routes.
* Sales.
* Stock.
* Collections.
* Returns.
* Expenses.
* Visits.

Phase 6 — Synchronization

* Bidirectional synchronization.
* Outbox and Inbox.
* Duplicate prevention.
* Conflict handling.
* Attachment transfers.
* Retry and recovery.

Phase 7 — Approval and Accounting

* Approval Center.
* Financial posting.
* Inventory posting.
* Settlement.
* Discrepancy handling.

Phase 8 — License Administration Mobile App

* Separate Flutter mobile project/application.
* Secure product-owner authentication.
* Customer management.
* License management.
* Activation request import.
* Device binding.
* Cryptographic license signing.
* License file export and transfer.
* Renewal.
* Revocation.
* Reissue.
* Audit history.

Phase 9 — Reporting and Advanced Features

* Reports.
* PDF and Excel exports.
* Backup.
* Restore.
* Notifications.
* Advanced analytics.

Phase 10 — Testing and Production Release

* Full business workflow tests.
* Security tests.
* Offline tests.
* Synchronization tests.
* Windows release.
* macOS release.
* Android release.
* iOS release.

Do not skip phases without explaining why.
14. Testing Strategy
Implement unit, integration, and end-to-end tests.
Unit Tests
Test:

* Stock calculations.
* Unit conversion.
* Pricing.
* Discounts.
* Invoice calculations.
* Collections.
* Returns.
* Settlement.
* Permissions.
* License validation.
* License expiration.
* Device binding.

Integration Tests
Test:

* Database operations.
* Migrations.
* API authentication.
* Device pairing.
* Bidirectional synchronization.
* Approval workflows.
* Inventory posting.
* Financial posting.
* Backup and restore.
* License import and signature verification.

End-to-End Tests
Simulate a complete business day:

1. Create a trip.
2. Assign a representative.
3. Load stock.
4. Download data to the mobile device.
5. Disconnect the mobile device from the network.
6. Create invoices.
7. Record collections.
8. Record returns.
9. Record expenses.
10. Record customer visits.
11. Reconnect to the warehouse.
12. Synchronize all operations.
13. Review and approve selected operations.
14. Reject selected operations.
15. Complete settlement.
16. Verify final inventory balances.
17. Verify financial balances.
18. Verify audit history.

Also test multiple representatives synchronizing at the same time, interrupted connections, repeated uploads, and application restarts.
15. Code Quality Rules
Follow:

* SOLID principles.
* Clean Architecture where appropriate.
* Modular feature-based structure.
* Typed models.
* Repository pattern.
* Dependency injection.
* Database migrations.
* Consistent error handling.
* Automated tests.
* Maintainable code.
* Clear documentation.

Never:

* Use fake production implementations.
* Hardcode secrets.
* Ignore errors silently.
* Introduce unnecessary internet dependencies.
* Modify business rules without documenting them.
* Delete existing functionality without permission.
* Create duplicate components unnecessarily.
* Mark operations approved automatically.
* Modify original submitted operations during review.
* Allow mobile clients to access SQLite files directly.

When an architectural decision has important trade-offs, document them before implementation.
16. Documentation
Maintain these documents:

* README.md
* BRAND_GUIDELINES.md
* ARCHITECTURE.md
* DATABASE_SCHEMA.md
* DATABASE_RELATIONSHIPS.md
* API_DOCUMENTATION.md
* SYNC_PROTOCOL.md
* BUSINESS_RULES.md
* SECURITY.md
* LICENSING.md
* INSTALLATION_GUIDE.md
* BACKUP_AND_RESTORE.md
* TESTING.md
* CHANGELOG.md
* PROJECT_PROGRESS.md

The documentation must reflect the actual implementation, not planned features presented as completed.
Keep PROJECT_PROGRESS.md updated after every meaningful phase.
17. Git and Agent Execution Rules
Before starting:

* Inspect the current Git branch.
* Inspect working tree changes.
* Never overwrite user changes.
* Never discard uncommitted work.

After each meaningful task or phase:

1. Review changed files.
2. Run relevant tests.
3. Run relevant analysis and build checks.
4. Fix issues caused by your changes.
5. Update documentation.
6. Update PROJECT_PROGRESS.md.
7. Summarize what was implemented.
8. Report any remaining issues.
9. Ask me explicitly whether I want you to commit.

Never commit automatically.
Never force-push, rewrite Git history, or perform destructive Git operations without my explicit authorization.
18. Final Deliverables
The final product must include:

1. Production-ready Windows Desktop application.
2. Production-ready macOS Desktop application.
3. Production-ready Android Representative application.
4. Production-ready iOS Representative application.
5. Separate Android License Administration application.
6. Separate iOS License Administration application.
7. Desktop local API server.
8. Central SQLite database.
9. Mobile local SQLite databases.
10. Reliable bidirectional offline synchronization.
11. Approval Center.
12. Inventory and financial management.
13. Device management.
14. Offline license activation and validation.
15. Cryptographically signed license issuance from the License Administration Mobile App.
16. License renewal and revocation workflows.
17. Backup and restore.
18. Complete branding assets.
19. Arabic and English localization.
20. Automated tests.
21. Technical documentation.
22. Installation and deployment guides.
23. Production release builds.

19. Most Important Product Principles
Always prioritize these principles:

1. Offline-first: the core system must work without internet.
2. Desktop is the central source of truth for warehouse business data.
3. Representative Mobile App works independently throughout the day.
4. Synchronization is bidirectional and reliable.
5. Received operations are not automatically approved.
6. Physical stock custody and financial posting are separate.
7. Every important business action is auditable.
8. No duplicate financial or inventory transactions.
9. License administration is handled through a separate private mobile application.
10. The License Administration Mobile App issues signed licenses to customer Desktop installations.
11. Customer Desktop installations validate licenses locally without internet.
12. Customer business data must never be destroyed because a license expires.
13. Security, reliability, and maintainability are more important than rushing implementation.
14. The result must be a real commercial product, not a prototype.

Before implementing each major phase, explain the planned approach and important decisions. Execute the work in manageable stages and keep the project progress documentation accurate.
````
