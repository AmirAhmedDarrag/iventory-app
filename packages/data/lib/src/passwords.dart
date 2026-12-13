import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

const minPasswordLength = 8;

/// Argon2id password hashes, stored as `argon2id$m$t$p$salt$hash` so the cost
/// can be raised later without invalidating existing passwords.
class PasswordHasher {
  const PasswordHasher({this.memoryKiB = 65536, this.iterations = 3});

  /// Cheaper parameters for phones, where the verifier only guards offline unlock.
  const PasswordHasher.mobile() : this(memoryKiB: 19456, iterations: 2);

  final int memoryKiB;
  final int iterations;

  Future<String> hash(String password) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final digest = await _derive(password, salt, memoryKiB, iterations, 1);
    return ['argon2id', memoryKiB, iterations, 1, base64.encode(salt), base64.encode(digest)].join(r'$');
  }

  static Future<bool> verify(String password, String stored) async {
    final parts = stored.split(r'$');
    if (parts.length != 6 || parts[0] != 'argon2id') return false;
    final expected = base64.decode(parts[5]);
    final actual = await _derive(
        password, base64.decode(parts[4]), int.parse(parts[1]), int.parse(parts[2]), int.parse(parts[3]));
    if (actual.length != expected.length) return false;
    var difference = 0;
    for (var i = 0; i < actual.length; i++) {
      difference |= actual[i] ^ expected[i];
    }
    return difference == 0;
  }

  static Future<List<int>> _derive(String password, List<int> salt, int m, int t, int p) =>
      Isolate.run(() async {
        final key = await Argon2id(memory: m, iterations: t, parallelism: p, hashLength: 32)
            .deriveKeyFromPassword(password: password, nonce: salt);
        return key.extractBytes();
      });
}
