import 'dart:convert';

const protocolVersion = 1;
const apiPrefix = '/api/v1';
const defaultPort = 8743;
const serviceType = '_khazanti._tcp';

/// Error codes of docs/API_DOCUMENTATION.md, plus two that only the client raises.
abstract final class ApiErrorCode {
  static const invalidRequest = 'invalid_request';
  static const unauthenticated = 'unauthenticated';
  static const deviceNotAuthorized = 'device_not_authorized';
  static const notFound = 'not_found';
  static const payloadTooLarge = 'payload_too_large';
  static const unsupportedVersion = 'unsupported_version';
  static const rateLimited = 'rate_limited';
  static const internal = 'internal';

  static const unreachable = 'unreachable';
  static const untrustedServer = 'untrusted_server';
}

/// The content of the pairing QR code shown by the desktop.
class PairingOffer {
  const PairingOffer(
      {required this.hosts, required this.port, required this.fingerprint, required this.token});

  factory PairingOffer.parse(String text) {
    final Object? json = jsonDecode(text.trim());
    if (json
        case {'v': protocolVersion, 'h': final List<Object?> hosts, 'p': final int port, 'f': final String f, 't': final String t}
        when hosts.isNotEmpty && port > 0 && port < 65536 && RegExp(r'^[0-9a-f]{64}$').hasMatch(f)) {
      return PairingOffer(hosts: hosts.cast<String>(), port: port, fingerprint: f, token: t);
    }
    throw const FormatException('Not a pairing code');
  }

  final List<String> hosts;
  final int port;

  /// SHA-256 of the desktop's certificate, in hex. The only thing the phone trusts.
  final String fingerprint;
  final String token;

  String encode() =>
      jsonEncode({'v': protocolVersion, 'h': hosts, 'p': port, 'f': fingerprint, 't': token});
}

/// Short form of a certificate fingerprint for people to compare by eye.
String shortFingerprint(String fingerprint) => [
      for (var i = 0; i < 16; i += 4) fingerprint.substring(i, i + 4).toUpperCase()
    ].join(' ');

class ServerHello {
  const ServerHello(
      {required this.userId,
      required this.representativeId,
      required this.serverEpoch,
      required this.serverTime,
      required this.deviceStatus,
      required this.representativeName,
      required this.representativeCode,
      required this.deviceCode});

  factory ServerHello.fromJson(Map<String, Object?> json) => ServerHello(
        userId: json['userId']! as String,
        representativeId: json['representativeId']! as String,
        serverEpoch: json['serverEpoch']! as String,
        serverTime: DateTime.fromMillisecondsSinceEpoch(json['serverTime']! as int, isUtc: true),
        deviceStatus: json['deviceStatus']! as String,
        representativeName: json['representativeName']! as String,
        representativeCode: json['representativeCode']! as String,
        deviceCode: json['deviceCode']! as String,
      );

  final String userId;
  final String representativeId;
  final String serverEpoch;
  final DateTime serverTime;
  final String deviceStatus;
  final String representativeName;
  final String representativeCode;
  final String deviceCode;

  Map<String, Object?> toJson() => {
        'protocol': protocolVersion,
        'userId': userId,
        'representativeId': representativeId,
        'serverEpoch': serverEpoch,
        'serverTime': serverTime.millisecondsSinceEpoch,
        'deviceStatus': deviceStatus,
        'representativeName': representativeName,
        'representativeCode': representativeCode,
        'deviceCode': deviceCode,
      };
}
