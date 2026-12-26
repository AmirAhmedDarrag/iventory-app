import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_server/khazanti_server.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'discovery.dart';
import 'fingerprint.dart';
import 'phone_link.dart';

/// Where the database key and recovery passphrase are kept.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class KeychainStore implements SecretStore {
  // The data protection keychain needs a signing team; the login keychain does not.
  static const _storage =
      FlutterSecureStorage(mOptions: MacOsOptions(useDataProtectionKeyChain: false));

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

const databaseKeyName = 'khazanti.desktop.database_key';
const databaseFileName = 'khazanti.db';
const recoveryPassphraseName = 'khazanti.desktop.recovery_passphrase';

typedef Arrival = ({String name, int accepted, int held, int refused, DateTime at});

/// Everything the desktop needs, opened once at startup.
class Services {
  Services._(this.database, this.secrets, this.dataDirectory, this.databaseKey, {PhoneLink Function(Entering)? link})
      : audit = AuditTrail(database),
        settings = AppSettings(database) {
    accounts = Accounts(database, audit);
    devices = DeviceRegistry(database, audit);
    backups = BackupService(database, audit, databaseKey: databaseKey, attachments: attachmentsDirectory);
    catalog = Catalog(database, audit);
    inventory = Inventory(database, audit, catalog);
    customers = CustomerBook(database, audit);
    dashboard = Dashboard(database);
    reports = Reports(database);
    notices = Notices(database);
    distribution = Distribution(database, audit, inventory);
    inbox = Inbox(database, audit, inventory, attachments: attachmentsDirectory);
    finance = Finance(database, audit);
    officeInvoices = OfficeInvoices(database, audit, distribution: distribution, finance: finance);
    excelImport = ExcelImport(
        accounts: accounts, catalog: catalog, customers: customers, officeInvoices: officeInvoices);
    approvals = Approvals(database, audit, inbox: inbox, inventory: inventory, finance: finance);
    settlements = Settlements(database, audit, inventory: inventory, finance: finance);
    entering = Entering(
        catalog: catalog,
        customers: customers,
        office: officeInvoices,
        approvals: approvals,
        settlements: settlements);
    this.link = link?.call(entering);
  }

  final DesktopDatabase database;
  final SecretStore secrets;
  final Directory dataDirectory;
  final String databaseKey;

  /// On a phone, its tie to the desktop.
  late final PhoneLink? link;

  /// On a phone: what the computer alone does is only looked at there. What may
  /// be entered goes through [entering].
  bool get viewOnly => link != null;
  final AuditTrail audit;
  final AppSettings settings;
  late final Accounts accounts;
  late final DeviceRegistry devices;
  late final BackupService backups;
  late final Catalog catalog;
  late final Inventory inventory;
  late final CustomerBook customers;
  late final Dashboard dashboard;
  late final Reports reports;
  late final Notices notices;
  late final Distribution distribution;
  late final OfficeInvoices officeInvoices;
  late final ExcelImport excelImport;

  /// All that is entered here or on a phone, and what is decided of it.
  late final Entering entering;
  late final Inbox inbox;
  late final Finance finance;
  late final Approvals approvals;
  late final Settlements settlements;
  late final Licensing licensing;
  late final recovery = Recovery(accounts, licensing);

  /// The licence as last checked. The database is told the same.
  final license = ValueNotifier<LicenseStatus>(const LicenseStatus(LicenseState.unlicensed));
  Timer? _licenseTimer;
  LocalServer? server;

  /// What an office user's phone handed in last.
  final arrived = ValueNotifier<Arrival?>(null);
  String? serverError;
  BonsoirBroadcast? _broadcast;

  static Future<Services> open(
      {Directory? directory, SecretStore? secrets, Map<String, List<int>>? licenseKeys}) async {
    final dataDirectory = directory ?? await getApplicationSupportDirectory();
    await dataDirectory.create(recursive: true);
    final store = secrets ?? KeychainStore();
    final file = File(p.join(dataDirectory.path, databaseFileName));
    var key = await store.read(databaseKeyName);
    if (key == null) {
      // Never make a new key over an existing database: the data would be lost.
      if (file.existsSync()) {
        throw const DatabaseOpenException('The key for this database is missing from the system keychain.');
      }
      key = _newKey();
      await store.write(databaseKeyName, key);
    }
    final passphrase = await store.read(recoveryPassphraseName);
    late final DesktopDatabase database;
    // Kept beside the data, whatever folder backups go to: it opens only with
    // this computer's key.
    database = await openDesktopDatabase(file, key,
        beforeMigration: () async => copyBeforeUpgrade(file, key!, Directory(p.join(dataDirectory.path, 'backups'))));
    final services = Services._(database, store, dataDirectory, key);
    services.licensing = Licensing(database, services.audit,
        secrets: (read: store.read, write: store.write),
        trustedKeys: licenseKeys ?? builtInLicenseKeys(),
        fingerprint: computerFingerprint);
    await services.licensing.reapply();
    await services.refreshLicense();
    services._licenseTimer = Timer.periodic(const Duration(hours: 1), (_) => services.refreshLicense());
    if (passphrase != null) await services._dailyBackup(passphrase);
    return services;
  }

  static String _newKey() {
    final random = Random.secure();
    return List.generate(32, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  static const _copyKeyName = 'khazanti.office.database_key';

  /// The program on a phone: a copy of what its user may see on the desktop, to
  /// be read. It has no licence, no server and no backups of its own.
  static Future<Services> openCopy(
      {Directory? directory, SecretStore? secrets, Future<List<Endpoint>> Function() discover = discoverDesktops}) async {
    final folder = directory ?? Directory(p.join((await getApplicationSupportDirectory()).path, 'office'));
    final store = secrets ?? KeychainStore();
    final file = File(p.join(folder.path, databaseFileName));
    Future<DesktopDatabase> open(String key) =>
        // What was entered under an older version must still be sent, so the
        // copy is brought up to date and not thrown away.
        openDesktopDatabase(file, key, beforeMigration: () async {});

    var key = await store.read(_copyKeyName);
    DesktopDatabase? database;
    if (key != null && file.existsSync()) {
      try {
        database = await open(key);
      } catch (error, stack) {
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      }
    }
    final empty = database == null;
    if (database == null) {
      // Not there yet, or not to be opened: the desktop has the original.
      if (folder.existsSync()) folder.deleteSync(recursive: true);
      folder.createSync(recursive: true);
      key = _newKey();
      await store.write(_copyKeyName, key);
      database = await open(key);
    }
    // What is taken away from someone is not left lying in the file.
    await database.customStatement('PRAGMA secure_delete = ON');
    await OfficeCopy.readOnly(database);
    late final PhoneLink link;
    final services = Services._(database, store, folder, key!,
        link: (entering) => link = PhoneLink(database!, store, entering, discover: discover));
    await link.load();
    if (empty && link.stage != LinkStage.unpaired) await link.forgetCopy();
    services.licensing = Licensing(database, services.audit,
        secrets: (read: store.read, write: store.write), trustedKeys: const {}, fingerprint: computerFingerprint);
    services.license.value = const LicenseStatus(LicenseState.valid);
    return services;
  }

  /// Language and appearance. On a phone they belong to it and not to its copy.
  Future<String?> preference(String name) =>
      link == null ? settings.read(name) : secrets.read('khazanti.office.$name');
  Future<void> setPreference(String name, String value) =>
      link == null ? settings.write(name, value) : secrets.write('khazanti.office.$name', value);

  /// What waits for this person; a copy is not what has to be backed up.
  Future<List<Notice>> noticesFor(Actor actor) async =>
      [for (final n in await notices.load(actor)) if (!viewOnly || n.kind != NoticeKind.noBackup) n];

  Directory get attachmentsDirectory => Directory(p.join(dataDirectory.path, 'attachments'));
  File get databaseFile => File(p.join(dataDirectory.path, databaseFileName));

  /// Backs up to the chosen folder, or beside the data when that folder is not
  /// there (an unplugged drive). Says which happened.
  Future<({File file, bool fellBack})> backUp(BackupKind kind) async {
    final passphrase = await secrets.read(recoveryPassphraseName);
    if (passphrase == null) throw const BackupException('no recovery passphrase');
    final chosen = await backupDirectory();
    try {
      return (file: await backups.create(chosen, passphrase, kind), fellBack: false);
    } on FileSystemException catch (error, stack) {
      final local = Directory(p.join(dataDirectory.path, 'backups'));
      if (p.equals(local.path, chosen.path)) rethrow;
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      await audit.record('backup.folder_missing');
      return (file: await backups.create(local, passphrase, kind), fellBack: true);
    }
  }

  /// Replaces everything with the backup. These services are closed afterwards
  /// and must be opened again. The current data is backed up first, and the
  /// replaced database file is also kept.
  Future<void> restore(File backup, String passphrase) async {
    // A wrong passphrase must fail before anything is closed.
    await BackupService.inspect(backup, passphrase);
    if (await accounts.hasUsers()) await backUp(BackupKind.preRestore);
    final target = databaseFile;
    await close();
    await BackupService.restore(
        backup: backup,
        passphrase: passphrase,
        database: target,
        databaseKey: databaseKey,
        attachments: attachmentsDirectory);
    // Later backups on this computer use the words that opened this one.
    await secrets.write(recoveryPassphraseName, passphrase);
  }

  /// Checked at startup, every hour and after an import.
  Future<void> refreshLicense() async {
    if (!viewOnly) license.value = await licensing.enforce();
  }

  Future<Directory> backupDirectory() async => Directory(
      await settings.read(AppSettings.backupDirectoryKey) ?? p.join(dataDirectory.path, 'backups'));

  Future<void> _dailyBackup(String passphrase) async {
    try {
      final today = DateTime.now().toUtc();
      final latest = (await backups.history()).firstOrNull;
      if (latest != null) {
        final at = DateTime.fromMillisecondsSinceEpoch(latest.createdAt, isUtc: true);
        if (today.difference(at) < const Duration(hours: 20)) return;
      }
      await backUp(BackupKind.daily);
    } catch (error, stack) {
      // A missing USB drive must not stop the business from opening.
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      await audit.record('backup.failed', detail: {'kind': 'daily'});
    }
  }

  Future<void> startServer({Object? address, int port = defaultPort, bool advertise = true}) async {
    void report(Object error, StackTrace stack) =>
        FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    try {
      final created = LocalServer(
        certificate: await ServerCertificate.loadOrCreate(settings),
        accounts: accounts,
        devices: devices,
        settings: settings,
        audit: audit,
        snapshots: FieldSnapshot(database),
        copies: OfficeCopy(database),
        entries: EntryDesk(database, audit, entering, onError: report),
        inbox: inbox,
        onError: report,
      )..onEntries = (name, {required accepted, required held, required refused}) =>
          arrived.value = (name: name, accepted: accepted, held: held, refused: refused, at: DateTime.now());
      await created.start(address: address, port: port);
      server = created;
      serverError = null;
    } on SocketException catch (e) {
      serverError = e.message;
      return;
    }
    // Windows 7 has no DNS service discovery, so there the phones are paired by
    // the code and the address, which always work.
    if (advertise && !Platform.isWindows) await _advertise();
  }

  /// Lets phones find the desktop again after its address changes. Pairing and
  /// manual entry work without it, so a failure is reported and ignored.
  Future<void> _advertise() async {
    try {
      final broadcast = BonsoirBroadcast(
          service: BonsoirService(name: 'Khazanti', type: serviceType, port: server!.port));
      await broadcast.ready;
      await broadcast.start();
      _broadcast = broadcast;
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    }
  }

  static Future<List<String>> localAddresses() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    return [
      for (final interface in interfaces)
        for (final address in interface.addresses)
          if (!address.isLoopback && !address.isLinkLocal) address.address
    ];
  }

  var _closed = false;

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _licenseTimer?.cancel();
    link?.dispose();
    await _broadcast?.stop();
    await server?.stop();
    await database.close();
  }
}
