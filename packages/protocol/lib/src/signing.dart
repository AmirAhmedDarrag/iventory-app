import 'dart:convert';

import 'package:cryptography/cryptography.dart';

final _ed25519 = Ed25519();

/// Fields are length-prefixed, so no two different inputs encode the same way.
List<int> signingBytes(List<String> fields) =>
    utf8.encode(fields.map((f) => '${utf8.encode(f).length}:$f').join());

/// Proves possession of the key being registered.
List<int> pairingMessage(String token, String publicKeyBase64) =>
    signingBytes(['khazanti-pair-v1', token, publicKeyBase64]);

/// Binds a login to one challenge and one server certificate.
List<int> sessionMessage(
        {required String deviceId,
        required String nonce,
        required String username,
        required String fingerprint}) =>
    signingBytes(['khazanti-session-v1', deviceId, nonce, username, fingerprint]);

/// Covers everything the desktop relies on about one operation. For an entry of
/// an office user, [representativeId] is the user's id.
List<int> operationMessage(
        {required String opId,
        required String deviceId,
        required String representativeId,
        required String? tripId,
        required int deviceSeq,
        required String type,
        required int schemaVersion,
        required int createdAt,
        required String payloadSha256}) =>
    signingBytes([
      'khazanti-op-v1', opId, deviceId, representativeId, tripId ?? '', '$deviceSeq', type, //
      '$schemaVersion', '$createdAt', payloadSha256
    ]);

/// The phone's signing key. [seed] is what gets kept in secure storage.
class DeviceKey {
  DeviceKey._(this.seed, this._pair, this.publicKey);

  static Future<DeviceKey> generate() async => _from(await _ed25519.newKeyPair());

  static Future<DeviceKey> fromSeed(List<int> seed) async => _from(await _ed25519.newKeyPairFromSeed(seed));

  static Future<DeviceKey> _from(SimpleKeyPair pair) async => DeviceKey._(
      await pair.extractPrivateKeyBytes(), pair, (await pair.extractPublicKey()).bytes);

  final List<int> seed;
  final List<int> publicKey;
  final SimpleKeyPair _pair;

  Future<List<int>> sign(List<int> message) async =>
      (await _ed25519.sign(message, keyPair: _pair)).bytes;
}

Future<bool> verifyDeviceSignature(List<int> message, List<int> signature, List<int> publicKey) async {
  if (publicKey.length != 32 || signature.length != 64) return false;
  return _ed25519.verify(message,
      signature: Signature(signature, publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519)));
}
