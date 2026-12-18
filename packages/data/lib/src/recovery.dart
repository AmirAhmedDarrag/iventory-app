import 'dart:math';

import 'package:khazanti_license_format/khazanti_license_format.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'licensing.dart';

/// The way back in for an owner who forgot the username or the password. The
/// desktop shows a code, the product owner signs an answer to exactly that code,
/// and the answer works once, on that computer only.
class Recovery {
  Recovery(this._accounts, this._licensing, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// How long a code waits for its answer.
  static const lifetime = Duration(days: 7);

  // In the system's secure store and not in the database: restoring an older
  // backup must not bring a used code back.
  static const _pendingKey = 'khazanti.desktop.password_reset';

  final Accounts _accounts;
  final Licensing _licensing;
  final DateTime Function() _clock;

  Future<String?> _pending() async {
    final parts = (await _licensing.secrets.read(_pendingKey) ?? '').split(':');
    final made = parts.length == 2 ? int.tryParse(parts.last) : null;
    if (made == null) return null;
    final age = _clock().toUtc().millisecondsSinceEpoch - made;
    return age > lifetime.inMilliseconds ? null : parts.first;
  }

  /// The code to send. It stays the same until it is used or grows old, so
  /// closing the application does not waste the answer on its way.
  Future<String> code() async {
    var request = await _pending();
    if (request == null) {
      final random = Random.secure();
      request = List.generate(
          ResetCode.nonceLength, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await _licensing.secrets.write(_pendingKey, '$request:${_clock().toUtc().millisecondsSinceEpoch}');
    }
    return ResetCode.encode(await _licensing.deviceCode(), [
      for (var i = 0; i < request.length; i += 2) int.parse(request.substring(i, i + 2), radix: 16),
    ]);
  }

  /// Checks an answer and names the owner accounts it opens. Changes nothing.
  Future<List<User>> check(String answer) async {
    final reset = parsePasswordReset(await verifyLicenseFile(answer, _licensing.trustedKeys));
    if (reset.device != DeviceCode.toFingerprintHex(await _licensing.deviceCode())) {
      throw const LicenseException(LicenseRejection.wrongDevice);
    }
    if (reset.request != await _pending()) throw const LicenseException(LicenseRejection.oldSequence);
    return _accounts.owners();
  }

  /// Sets the new password and spends the answer.
  Future<void> finish(String answer, String userId, String password) async {
    await check(answer);
    await _accounts.recoverOwner(userId, password);
    await _licensing.secrets.write(_pendingKey, '');
  }
}
