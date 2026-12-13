import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';
import 'package:khazanti_data/khazanti_data.dart';

/// The desktop's own certificate. Phones pin its fingerprint, so no public
/// certificate authority and no fixed address are needed.
class ServerCertificate {
  ServerCertificate(this.certificatePem, this.privateKeyPem);

  final String certificatePem;
  final String privateKeyPem;

  String get fingerprint => sha256
      .convert(base64.decode(certificatePem.replaceAll(RegExp(r'-----[A-Z ]+-----|\s'), '')))
      .toString();

  SecurityContext securityContext() => SecurityContext()
    ..useCertificateChainBytes(utf8.encode(certificatePem))
    ..usePrivateKeyBytes(utf8.encode(privateKeyPem));

  /// Loads the stored certificate, creating it on first run. It lives in the
  /// encrypted database, so a restored backup keeps paired phones working.
  static Future<ServerCertificate> loadOrCreate(AppSettings settings) async {
    final certificate = await settings.read(AppSettings.certificateKey);
    final privateKey = await settings.read(AppSettings.privateKeyKey);
    if (certificate != null && privateKey != null) return ServerCertificate(certificate, privateKey);
    final created = await Isolate.run(_generate);
    await settings.write(AppSettings.privateKeyKey, created.privateKeyPem);
    await settings.write(AppSettings.certificateKey, created.certificatePem);
    return created;
  }

  static ServerCertificate _generate() {
    final pair = CryptoUtils.generateEcKeyPair();
    final privateKey = pair.privateKey as ECPrivateKey;
    final publicKey = pair.publicKey as ECPublicKey;
    final request = X509Utils.generateEccCsrPem({'CN': 'khazanti-desktop'}, privateKey, publicKey);
    final serial = Random.secure().nextInt(1 << 31) + 1;
    final certificate = X509Utils.generateSelfSignedCertificate(privateKey, request, 3650, serialNumber: '$serial');
    return ServerCertificate(certificate, CryptoUtils.encodeEcPrivateKeyToPem(privateKey));
  }
}
