# Khazanti · خزانتي

Offline Warehouse & Distribution Management System.

Built so far: the foundation, the desktop core (products, stock, customers), distribution, offline field sales, synchronisation, approval, accounting and settlement, licensing, reports and restore. Release builds and testing on real devices are still to come. See [progress](PROJECT_PROGRESS.md) for what is verified.

Three applications: Desktop Management (Windows, macOS), Representative (Android, iOS) and a private License Administration app (Android, iOS). Works without internet; phones sync with the desktop over warehouse Wi-Fi.

## Development
```bash
flutter pub get
```
```bash
flutter analyze
```
```bash
cd apps/desktop && flutter run -d macos
```
A desktop build records new work only once activated; see [Licensing](docs/LICENSING.md) §11.

Test commands are in [Testing](docs/TESTING.md).

## Documents
- [Requirements (original brief)](docs/REQUIREMENTS.md)
- [Progress and plan](PROJECT_PROGRESS.md) · [Changelog](CHANGELOG.md)
- [Architecture](docs/ARCHITECTURE.md) · [Business rules](docs/BUSINESS_RULES.md)
- [Database schema](docs/DATABASE_SCHEMA.md) · [Relationships](docs/DATABASE_RELATIONSHIPS.md)
- [Sync protocol](docs/SYNC_PROTOCOL.md) · [API](docs/API_DOCUMENTATION.md)
- [Security](docs/SECURITY.md) · [Licensing](docs/LICENSING.md)
- [Backup and restore](docs/BACKUP_AND_RESTORE.md) · [Testing](docs/TESTING.md) · [Installation](docs/INSTALLATION_GUIDE.md)
- [Brand identity](docs/BRAND_IDENTITY.md) · [Design system](docs/DESIGN_SYSTEM.md)
- Redesign: [report](docs/FINAL_REPORT.md) · [inventory](docs/APP_INVENTORY.md) · [audit](docs/APP_AUDIT.md) · [plan](docs/IMPROVEMENT_PLAN.md) · [log](docs/IMPLEMENTATION_LOG.md)
