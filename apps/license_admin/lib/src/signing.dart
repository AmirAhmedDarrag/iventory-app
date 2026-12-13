/// The only code anywhere that can create a licence. It must never move into a
/// package the customer applications use.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

class WrongPassphrase implements Exception {
  const WrongPassphrase();
}

List<int> _random(int length) {
  final random = Random.secure();
  return List.generate(length, (_) => random.nextInt(256));
}

Future<SecretKey> _derive(String passphrase, List<int> salt) => Isolate.run(() =>
    Argon2id(memory: 19456, iterations: 3, parallelism: 1, hashLength: 32)
        .deriveKeyFromPassword(password: passphrase, nonce: salt));

/// AES-256-GCM under a key derived from [passphrase].
Future<Map<String, Object?>> seal(List<int> clear, String passphrase) async {
  final salt = _random(16);
  final box = await AesGcm.with256bits().encrypt(clear, secretKey: await _derive(passphrase, salt));
  return {
    'salt': base64.encode(salt),
    'nonce': base64.encode(box.nonce),
    'data': base64.encode(box.cipherText),
    'mac': base64.encode(box.mac.bytes),
  };
}

Future<List<int>> unseal(Map<String, Object?> sealed, String passphrase) async {
  List<int> part(String name) => base64.decode(sealed[name]! as String);
  try {
    return await AesGcm.with256bits().decrypt(
        SecretBox(part('data'), nonce: part('nonce'), mac: Mac(part('mac'))),
        secretKey: await _derive(passphrase, part('salt')));
  } on SecretBoxAuthenticationError {
    throw const WrongPassphrase();
  }
}

/// The signing key as it is stored: the seed is readable only with the
/// passphrase; the public half is what desktops are built with.
class SigningKey {
  const SigningKey(this.keyId, this.publicKey, this.sealedSeed);
  final String keyId;
  final List<int> publicKey;
  final Map<String, Object?> sealedSeed;

  static Future<SigningKey> create(String passphrase) async {
    final seed = _random(32);
    try {
      final pair = await Ed25519().newKeyPairFromSeed(seed);
      final publicKey = (await pair.extractPublicKey()).bytes;
      final keyId = 'k${encodeSegment(publicKey).substring(0, 8)}';
      return SigningKey(keyId, publicKey, await seal(seed, passphrase));
    } finally {
      seed.fillRange(0, seed.length, 0);
    }
  }

  /// What the desktop build is given. Public: it cannot sign anything.
  String get buildValue => '$keyId:${encodeSegment(publicKey)}';

  String encode() =>
      jsonEncode({'keyId': keyId, 'publicKey': base64.encode(publicKey), 'seed': sealedSeed});

  static SigningKey decode(String text) {
    final map = jsonDecode(text) as Map<String, Object?>;
    return SigningKey(map['keyId']! as String, base64.decode(map['publicKey']! as String),
        map['seed']! as Map<String, Object?>);
  }

  /// Signs `KZTL1.<payload>`. The seed is in memory only while this runs.
  Future<String> sign(Map<String, Object?> payload, String passphrase) async {
    final seed = await unseal(sealedSeed, passphrase);
    try {
      final unsigned = unsignedText(licensePrefix, {...payload, 'keyId': keyId});
      final signature = await Ed25519()
          .sign(utf8.encode(unsigned), keyPair: await Ed25519().newKeyPairFromSeed(seed));
      return '$unsigned.${encodeSegment(signature.bytes)}';
    } finally {
      try {
        seed.fillRange(0, seed.length, 0);
      } on UnsupportedError {
        // The decrypted list may be read-only; it is dropped either way.
      }
    }
  }
}
