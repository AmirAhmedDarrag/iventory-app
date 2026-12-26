import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:uuid/uuid.dart';

import 'audit.dart';
import 'desktop_database.dart';
import 'passwords.dart';
import 'records.dart' show Removal;

/// The signed-in person on whose behalf a change is made.
class Actor {
  const Actor({required this.userId, required this.displayName, required this.role, Set<Permission>? chosen})
      : _chosen = chosen;
  final String userId;
  final String displayName;
  final Role role;

  /// What the owner chose for them, in place of what their role may do.
  final Set<Permission>? _chosen;

  /// The owner may always do everything.
  Set<Permission> get permissions => role == Role.owner ? role.permissions : _chosen ?? role.permissions;
  bool may(Permission permission) => permissions.contains(permission);
}

/// What an office user may see and do.
Set<Permission> permissionsOf(User user) => actorOf(user).permissions;

/// An office user as they stand now, for a phone that signed in earlier.
Actor actorOf(User user) =>
    Actor(userId: user.id, displayName: user.displayName, role: Role.parse(user.roleId), chosen: _chosenFor(user));

Set<Permission>? _chosenFor(User user) {
  final codes = user.permissions?.split(' ');
  return codes == null ? null : staffPermissions(Permission.values.where((p) => codes.contains(p.code)));
}

/// Where an office user's name and password open the program. A phone also has to
/// be paired for them first.
enum SignsInFrom {
  both,
  computer,
  phone;

  static SignsInFrom of(User user) => values.byName(user.signsInFrom);
  bool get onComputer => this != phone;
  bool get onPhone => this != computer;
}

/// As it is kept: nothing when it is no more and no less than the role's.
String? _kept(Role role, Set<Permission>? chosen) {
  if (chosen == null) return null;
  final held = staffPermissions(chosen), usual = role.permissions;
  if (held.length == usual.length && held.containsAll(usual)) return null;
  return [for (final p in Permission.values) if (held.contains(p)) p.code].join(' ');
}

enum AccountError { usernameTaken, weakPassword, ownerExists, codeTaken, invalidInput, wrongPassword, openTrip }

class AccountException implements Exception {
  const AccountException(this.error);
  final AccountError error;
  @override
  String toString() => 'AccountException(${error.name})';
}

class SignInResult {
  const SignInResult.success(Actor this.actor)
      : lockedUntil = null,
        phoneOnly = false;
  const SignInResult.failure({this.lockedUntil, this.phoneOnly = false}) : actor = null;
  final Actor? actor;
  final DateTime? lockedUntil;

  /// The name and password are right, but they open the program on a phone only.
  final bool phoneOnly;
}

typedef RepresentativeAccount = ({Representative representative, User user});

class Accounts {
  Accounts(this._db, this._audit,
      {PasswordHasher hasher = const PasswordHasher(), DateTime Function()? clock})
      : _hasher = hasher,
        _clock = clock ?? DateTime.now;

  static const _attemptsBeforeLock = 5;

  final DesktopDatabase _db;
  final AuditTrail _audit;
  final PasswordHasher _hasher;
  final DateTime Function() _clock;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  Future<bool> hasUsers() async => (await (_db.select(_db.users)..limit(1)).get()).isNotEmpty;

  /// First run only. There are no default credentials.
  Future<Actor> createOwner(
      {required String username, required String displayName, required String password}) async {
    final hash = await _checkAndHash(username, displayName, password);
    return _db.transaction(() async {
      if (await hasUsers()) throw const AccountException(AccountError.ownerExists);
      final id = const Uuid().v7();
      await _insertUser(id, username, displayName, hash, Role.owner);
      await _audit.record('user.owner_created', userId: id, entity: 'user', entityId: id);
      return Actor(userId: id, displayName: displayName.trim(), role: Role.owner);
    });
  }

  Future<String> createUser(Actor actor,
      {required String username,
      required String displayName,
      required String password,
      required Role role,
      Set<Permission>? chosen,
      SignsInFrom from = SignsInFrom.both,
      bool entriesWait = false}) async {
    requirePermission(actor.permissions, Permission.usersManage);
    if (!Role.staff.contains(role)) throw const AccountException(AccountError.invalidInput);
    final hash = await _checkAndHash(username, displayName, password);
    return _db.transaction(() async {
      final id = const Uuid().v7();
      final kept = _kept(role, chosen);
      await _insertUser(id, username, displayName, hash, role,
          permissions: kept, from: from, entriesWait: entriesWait);
      await _audit.record('user.created',
          userId: actor.userId,
          entity: 'user',
          entityId: id,
          detail: {
            'role': role.code,
            if (kept != null) 'permissions': kept,
            if (from != SignsInFrom.both) 'from': from.name,
            if (entriesWait) 'entries_wait': true,
          });
      return id;
    });
  }

  Future<String> createRepresentative(Actor actor,
      {required String username,
      required String displayName,
      required String password,
      required String code}) async {
    requirePermission(actor.permissions, Permission.usersManage);
    final normalized = code.trim().toUpperCase();
    // The code becomes part of every document number made on the phone.
    if (!RegExp(r'^[A-Z0-9]{1,8}$').hasMatch(normalized)) {
      throw const AccountException(AccountError.invalidInput);
    }
    final hash = await _checkAndHash(username, displayName, password);
    return _db.transaction(() async {
      final taken = await (_db.select(_db.representatives)..where((r) => r.code.equals(normalized)))
          .getSingleOrNull();
      if (taken != null) throw const AccountException(AccountError.codeTaken);
      final userId = const Uuid().v7();
      final id = const Uuid().v7();
      await _insertUser(userId, username, displayName, hash, Role.representative);
      await _db.into(_db.representatives).insert(
          RepresentativesCompanion.insert(id: id, code: normalized, userId: userId, updatedAt: _now));
      await _audit.record('representative.created',
          userId: actor.userId, entity: 'representative', entityId: id);
      return id;
    });
  }

  Future<List<RepresentativeAccount>> representatives() async {
    final query = _db.select(_db.representatives).join(
        [innerJoin(_db.users, _db.users.id.equalsExp(_db.representatives.userId))])
      ..orderBy([OrderingTerm.asc(_db.representatives.code)]);
    return [
      for (final row in await query.get())
        (representative: row.readTable(_db.representatives), user: row.readTable(_db.users))
    ];
  }

  /// Changes what an office user is and may do, and where they sign in, from the
  /// next time they do. [chosen] null is what the role may do, and [from] null
  /// leaves it as it is. The owner's cannot be changed.
  Future<void> setAccess(Actor actor, String userId,
      {required Role role, Set<Permission>? chosen, SignsInFrom? from, bool? entriesWait}) async {
    requirePermission(actor.permissions, Permission.usersManage);
    if (!Role.staff.contains(role)) throw const AccountException(AccountError.invalidInput);
    await _db.transaction(() async {
      final old = await (_db.select(_db.users)..where((u) => u.id.equals(userId))).getSingle();
      if (!Role.staff.contains(Role.parse(old.roleId))) throw const AccountException(AccountError.invalidInput);
      final kept = _kept(role, chosen), place = from?.name ?? old.signsInFrom;
      final wait = entriesWait == null ? old.entriesWait : (entriesWait ? 1 : 0);
      if (old.roleId == role.code && old.permissions == kept && old.signsInFrom == place && old.entriesWait == wait) {
        return;
      }
      await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(UsersCompanion(
          roleId: Value(role.code), permissions: Value(kept), signsInFrom: Value(place), entriesWait: Value(wait), updatedAt: Value(_now)));
      await _audit.record('user.access_changed',
          userId: actor.userId,
          entity: 'user',
          entityId: userId,
          detail: {
            'role': role.code,
            if (kept != null) 'permissions': kept,
            if (place != old.signsInFrom) 'from': place,
            if (wait != old.entriesWait) 'entries_wait': wait == 1,
          });
    });
  }

  /// Changes the name a user is shown by. The sign-in name and the role stay.
  Future<void> rename(Actor actor, String userId, String displayName) async {
    requirePermission(actor.permissions, Permission.usersManage);
    final name = displayName.trim();
    if (name.isEmpty) throw const AccountException(AccountError.invalidInput);
    await (_db.update(_db.users)..where((u) => u.id.equals(userId)))
        .write(UsersCompanion(displayName: Value(name), updatedAt: Value(_now)));
    await _audit.record('user.renamed', userId: actor.userId, entity: 'user', entityId: userId);
  }

  /// A new password for someone who lost theirs; it also lifts a lock. A phone
  /// asks for it the next time it reaches the desktop.
  Future<void> resetPassword(Actor actor, String userId, String password) async {
    requirePermission(actor.permissions, Permission.usersManage);
    await _setPassword(userId, password);
    await _audit.record('user.password_reset', userId: actor.userId, entity: 'user', entityId: userId);
  }

  /// Owner accounts that may sign in.
  Future<List<User>> owners() => (_db.select(_db.users)
        ..where((u) => u.roleId.equals(Role.owner.code) & u.isActive.equals(1))
        ..orderBy([(u) => OrderingTerm.asc(u.username)]))
      .get();

  /// Without anyone signed in, so only [Recovery] may call it, after checking
  /// the product owner's answer. Other people ask their owner instead.
  Future<void> recoverOwner(String userId, String password) async {
    if (!(await owners()).any((u) => u.id == userId)) throw const AccountException(AccountError.invalidInput);
    await _setPassword(userId, password);
    await _audit.record('user.password_recovered', entity: 'user', entityId: userId);
  }

  /// One's own password. Wrong guesses of the old one count towards the lock.
  Future<void> changePassword(Actor actor, {required String current, required String next}) async {
    final user = await (_db.select(_db.users)..where((u) => u.id.equals(actor.userId))).getSingle();
    if ((await checkCredentials(user.username, current)).actor == null) {
      throw const AccountException(AccountError.wrongPassword);
    }
    await _setPassword(actor.userId, next);
    await _audit.record('user.password_changed', userId: actor.userId, entity: 'user', entityId: actor.userId);
  }

  Future<void> _setPassword(String userId, String password) async {
    if (password.length < minPasswordLength) throw const AccountException(AccountError.weakPassword);
    final hash = await _hasher.hash(password);
    final changed = await (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(UsersCompanion(
        passwordHash: Value(hash),
        failedLogins: const Value(0),
        lockedUntil: const Value(null),
        updatedAt: Value(_now)));
    if (changed != 1) throw const AccountException(AccountError.invalidInput);
  }

  /// Stops or allows an office user's sign-in. Their records stay. Nobody can
  /// shut themselves out, so there is always one owner left.
  Future<void> setActive(Actor actor, String userId, {required bool active}) async {
    requirePermission(actor.permissions, Permission.usersManage);
    if (userId == actor.userId) throw const AccountException(AccountError.invalidInput);
    if (!active && await _onTheRoad(userId)) throw const AccountException(AccountError.openTrip);
    await (_db.update(_db.users)..where((u) => u.id.equals(userId)))
        .write(UsersCompanion(isActive: Value(active ? 1 : 0), updatedAt: Value(_now)));
    await _audit.record(active ? 'user.activated' : 'user.suspended',
        userId: actor.userId, entity: 'user', entityId: userId);
  }

  /// Whether this is a representative with a trip to finish: their phone has to
  /// be able to hand in what it holds.
  Future<bool> _onTheRoad(String userId) async => (await _db.customSelect(
          'SELECT 1 FROM trips t JOIN representatives r ON r.id = t.representative_id '
          "WHERE r.user_id = ? AND t.status IN ('loading','in_progress','returned','settling') LIMIT 1",
          variables: [Variable.withString(userId)]).get())
      .isNotEmpty;

  /// Deletes an office user or a representative who never did anything;
  /// otherwise stops their sign-in, because records carry their name.
  Future<Removal> remove(Actor actor, String userId) async {
    requirePermission(actor.permissions, Permission.usersManage);
    if (userId == actor.userId) throw const AccountException(AccountError.invalidInput);
    return _db.transaction(() async {
      final acted = await (_db.select(_db.auditLogs)
            ..where((a) => a.userId.equals(userId))
            ..limit(1))
          .get();
      if (acted.isEmpty) {
        try {
          await _db.transaction(() async {
            final rep = _db.selectOnly(_db.representatives)
              ..addColumns([_db.representatives.id])
              ..where(_db.representatives.userId.equals(userId));
            await (_db.delete(_db.cashboxes)..where((c) => c.representativeId.isInQuery(rep))).go();
            await (_db.delete(_db.stockAccounts)..where((a) => a.representativeId.isInQuery(rep))).go();
            await (_db.delete(_db.representatives)..where((r) => r.userId.equals(userId))).go();
            await (_db.delete(_db.users)..where((u) => u.id.equals(userId))).go();
          }, requireNew: true);
          await _audit.record('user.deleted', userId: actor.userId, entity: 'user', entityId: userId);
          return Removal.deleted;
        } on Exception catch (e) {
          if (!e.toString().contains('FOREIGN KEY constraint failed')) rethrow;
        }
      }
      await setActive(actor, userId, active: false);
      return Removal.archived;
    });
  }

  Future<List<User>> officeUsers() => (_db.select(_db.users)
        ..where((u) => u.roleId.equals(Role.representative.code).not())
        ..orderBy([(u) => OrderingTerm.asc(u.username)]))
      .get();

  /// Desktop sign-in. Representatives are refused here, and so is whoever was
  /// given a phone only.
  Future<SignInResult> signIn(String username, String password) async {
    final result = await checkCredentials(username, password);
    final actor = result.actor;
    if (actor == null) return result;
    if (!actor.role.canUseDesktop) return const SignInResult.failure();
    final user = await (_db.select(_db.users)..where((u) => u.id.equals(actor.userId))).getSingle();
    return SignsInFrom.of(user).onComputer ? result : const SignInResult.failure(phoneOnly: true);
  }

  /// Verifies a password for any role, with a growing lock after repeated failures.
  Future<SignInResult> checkCredentials(String username, String password) async {
    final user = await (_db.select(_db.users)..where((u) => u.username.equals(username.trim())))
        .getSingleOrNull();
    if (user == null) {
      // Spend the same time as a real check, so usernames cannot be probed.
      await _hasher.hash(password);
      return const SignInResult.failure();
    }
    final lockedUntil = user.lockedUntil;
    if (lockedUntil != null && lockedUntil > _now) {
      return SignInResult.failure(lockedUntil: DateTime.fromMillisecondsSinceEpoch(lockedUntil, isUtc: true));
    }
    final ok = await PasswordHasher.verify(password, user.passwordHash) && user.isActive == 1;
    final mine = _db.update(_db.users)..where((u) => u.id.equals(user.id));
    if (ok) {
      await mine.write(const UsersCompanion(failedLogins: Value(0), lockedUntil: Value(null)));
      await _audit.record('auth.signed_in', userId: user.id);
      return SignInResult.success(actorOf(user));
    }
    final failures = user.failedLogins + 1;
    final over = failures - _attemptsBeforeLock;
    final until = over >= 0 ? _now + Duration(minutes: 1 << over.clamp(0, 6)).inMilliseconds : null;
    await mine.write(UsersCompanion(failedLogins: Value(failures), lockedUntil: Value(until)));
    await _audit.record('auth.failed', userId: user.id);
    return SignInResult.failure(
        lockedUntil: until == null ? null : DateTime.fromMillisecondsSinceEpoch(until, isUtc: true));
  }

  Future<String> _checkAndHash(String username, String displayName, String password) {
    if (username.trim().isEmpty || displayName.trim().isEmpty) {
      throw const AccountException(AccountError.invalidInput);
    }
    if (password.length < minPasswordLength) throw const AccountException(AccountError.weakPassword);
    return _hasher.hash(password);
  }

  Future<void> _insertUser(String id, String username, String displayName, String hash, Role role,
      {String? permissions, SignsInFrom from = SignsInFrom.both, bool entriesWait = false}) async {
    final existing = await (_db.select(_db.users)..where((u) => u.username.equals(username.trim())))
        .getSingleOrNull();
    if (existing != null) throw const AccountException(AccountError.usernameTaken);
    await _db.into(_db.users).insert(UsersCompanion.insert(
          id: id,
          username: username.trim(),
          displayName: displayName.trim(),
          passwordHash: hash,
          roleId: role.code,
          permissions: Value(permissions),
          signsInFrom: Value(from.name),
          entriesWait: Value(entriesWait ? 1 : 0),
          createdAt: _now,
          updatedAt: _now,
        ));
  }
}
